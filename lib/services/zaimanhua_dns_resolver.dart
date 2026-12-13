import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:zai_m3e/app/log.dart';

/// Parsed DNS-over-HTTPS JSON response containing IPv4 answers and CNAMEs.
class DohQueryResult {
  final List<InternetAddress> addresses;
  final List<String> cnames;
  final int minTtlSeconds;

  const DohQueryResult({
    this.addresses = const [],
    this.cnames = const [],
    this.minTtlSeconds = 300,
  });
}

class _CachedDnsEntry {
  final List<InternetAddress> addresses;
  final DateTime expiresAt;

  const _CachedDnsEntry(this.addresses, this.expiresAt);
}

typedef SystemLookupFn = Future<List<InternetAddress>> Function(String host);
typedef DohFetcherFn = Future<DohQueryResult?> Function(
    Uri endpoint, String host);
typedef TlsVerifierFn = Future<bool> Function(
    InternetAddress address, String host, int port);
typedef NowProviderFn = DateTime Function();

/// Anti-pollution DNS resolver for `zaimanhua.com` and all its subdomains.
///
/// - Known CDN hosts (`images`, `manhua`, `www`, `m.zaimanhua.com`) resolve
///   through their unpolluted Volcano Engine GSLB CNAMEs using system DNS first
///   (preserving local ISP edge routing), then falling back to domestic DoH.
/// - Origin/API and unknown subdomains query domestic IP-based DoH endpoints in
///   parallel, follow external CNAMEs when present, actively verify TLS against
///   the target hostname to filter out poisoned IPs, and fall back to verified
///   Volcano Engine origin IPs if needed.
class ZaimanhuaDnsResolver {
  static final ZaimanhuaDnsResolver instance = ZaimanhuaDnsResolver();

  static const Duration _cdnCacheTtl = Duration(minutes: 5);
  static const Duration _originCacheTtl = Duration(minutes: 10);
  static const Duration _dohTimeout = Duration(seconds: 4);
  static const Duration _tlsProbeTimeout = Duration(milliseconds: 3500);

  /// Known Volcano Engine GSLB CNAME targets for CDN-backed subdomains.
  static const Map<String, String> knownCnameTargets = {
    'images.zaimanhua.com': 'images.zaimanhua.com.volcgslb-mlt.com',
    'manhua.zaimanhua.com': 'manhua.zaimanhua.com.volcgslb.com',
    'www.zaimanhua.com': 'www.zaimanhua.com.volcgslb.com',
    'm.zaimanhua.com': 'm.zaimanhua.com.volcgslb.com',
  };

  /// Verified Volcano Engine origin IPs used only when all DoH lookups fail
  /// or return poisoned addresses.
  static const Map<String, List<String>> fallbackOriginIps = {
    'v4api.zaimanhua.com': ['180.184.48.126'],
    'account-api.zaimanhua.com': ['180.184.48.126'],
    'zt.zaimanhua.com': ['101.126.26.201'],
    'v3api.zaimanhua.com': ['101.126.26.201'],
    'zaimanhua.com': ['101.126.26.201'],
  };

  /// Domestic IP-based DoH JSON endpoints ordered by reliability.
  static final List<Uri> dohEndpoints = [
    Uri.parse('https://1.12.12.12/resolve'),
    Uri.parse('https://120.53.53.53/resolve'),
    Uri.parse('https://223.5.5.5/resolve'),
    Uri.parse('https://223.6.6.6/resolve'),
  ];

  final SystemLookupFn _systemLookup;
  final DohFetcherFn _dohFetcher;
  final TlsVerifierFn _tlsVerifier;
  final NowProviderFn _now;

  final Map<String, _CachedDnsEntry> _cache = {};
  final Map<String, Future<List<InternetAddress>>> _inFlight = {};

  ZaimanhuaDnsResolver({
    SystemLookupFn? systemLookup,
    DohFetcherFn? dohFetcher,
    TlsVerifierFn? tlsVerifier,
    NowProviderFn? nowProvider,
  })  : _systemLookup = systemLookup ?? _defaultSystemLookup,
        _dohFetcher = dohFetcher ?? _defaultDohFetcher,
        _tlsVerifier = tlsVerifier ?? _defaultTlsVerifier,
        _now = nowProvider ?? DateTime.now;

  static String normalizeHost(String host) {
    var normalized = host.trim().toLowerCase();
    while (normalized.endsWith('.')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    return normalized;
  }

  /// Returns whether [host] belongs to `zaimanhua.com` or any of its subdomains.
  static bool isZaimanhuaHost(String host) {
    final normalized = normalizeHost(host);
    return normalized == 'zaimanhua.com' ||
        normalized.endsWith('.zaimanhua.com');
  }

  /// Parses an RFC 8484 / DNS-JSON response body for IPv4 `A` and `CNAME` records.
  static DohQueryResult parseDohJson(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      return const DohQueryResult();
    }
    final status = decoded['Status'];
    if (status is int && status != 0) {
      return const DohQueryResult();
    }
    final answer = decoded['Answer'];
    if (answer is! List) {
      return const DohQueryResult();
    }

    final addresses = <InternetAddress>[];
    final seenAddresses = <String>{};
    final cnames = <String>[];
    final seenCnames = <String>{};
    int? minTtl;

    for (final item in answer) {
      if (item is! Map) continue;
      final type = item['type'];
      final data = item['data']?.toString().trim();
      if (data == null || data.isEmpty) continue;

      final ttlRaw = item['TTL'] ?? item['ttl'];
      if (ttlRaw is int && ttlRaw > 0) {
        minTtl = minTtl == null ? ttlRaw : (ttlRaw < minTtl ? ttlRaw : minTtl);
      }

      if (type == 1) {
        final parsed = InternetAddress.tryParse(data);
        if (parsed != null &&
            parsed.type == InternetAddressType.IPv4 &&
            seenAddresses.add(parsed.address)) {
          addresses.add(parsed);
        }
      } else if (type == 5) {
        final cname = normalizeHost(data);
        if (cname.isNotEmpty && seenCnames.add(cname)) {
          cnames.add(cname);
        }
      }
    }

    return DohQueryResult(
      addresses: addresses,
      cnames: cnames,
      minTtlSeconds: minTtl ?? 300,
    );
  }

  void invalidate(String host) {
    _cache.remove(normalizeHost(host));
  }

  void clearCache() {
    _cache.clear();
  }

  /// Resolves [host] to one or more verified IPv4 addresses.
  Future<List<InternetAddress>> resolve(
    String host, {
    bool forceRefresh = false,
  }) async {
    final normalized = normalizeHost(host);
    if (normalized.isEmpty) {
      return const [];
    }

    final literal = InternetAddress.tryParse(normalized);
    if (literal != null) {
      return [literal];
    }

    if (!forceRefresh) {
      final cached = _cache[normalized];
      if (cached != null && _now().isBefore(cached.expiresAt)) {
        return cached.addresses;
      }
    } else {
      _cache.remove(normalized);
    }

    final existing = _inFlight[normalized];
    if (existing != null) {
      return existing;
    }

    final future = _resolveInternal(normalized);
    _inFlight[normalized] = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlight[normalized], future)) {
        _inFlight.remove(normalized);
      }
    }
  }

  Future<List<InternetAddress>> _resolveInternal(String host) async {
    final knownCname = knownCnameTargets[host];
    List<InternetAddress> resolved = const [];
    Duration cacheTtl = _originCacheTtl;

    if (knownCname != null) {
      cacheTtl = _cdnCacheTtl;
      resolved = await _resolveViaCname(
        originalHost: host,
        cnameTarget: knownCname,
      );
    } else {
      resolved = await _resolveOriginOrDynamicCname(host);
      if (resolved.isNotEmpty &&
          !fallbackOriginIps.containsKey(host)) {
        cacheTtl = _cdnCacheTtl;
      }
    }

    if (resolved.isEmpty) {
      resolved = await _resolveFromFallbackMap(host);
    }

    if (resolved.isEmpty) {
      resolved = await _safeSystemLookup(host);
    }

    if (resolved.isNotEmpty) {
      _cache[host] = _CachedDnsEntry(
        List.unmodifiable(resolved),
        _now().add(cacheTtl),
      );
      Log.d(
        'DNS resolved $host -> ${resolved.map((e) => e.address).join(', ')}',
      );
    } else {
      Log.w('DNS resolution failed for $host');
    }

    return resolved;
  }

  Future<List<InternetAddress>> _resolveViaCname({
    required String originalHost,
    required String cnameTarget,
  }) async {
    final systemCandidates = await _safeSystemLookup(cnameTarget);
    if (systemCandidates.isNotEmpty) {
      final verified = await _filterTlsVerified(systemCandidates, originalHost);
      if (verified.isNotEmpty) {
        return verified;
      }
    }

    final dohResults = await _queryDohInParallel(cnameTarget);
    final dohCandidates = _rankAddresses(dohResults);
    if (dohCandidates.isNotEmpty) {
      final verified = await _filterTlsVerified(dohCandidates, originalHost);
      if (verified.isNotEmpty) {
        return verified;
      }
    }

    return const [];
  }

  Future<List<InternetAddress>> _resolveOriginOrDynamicCname(
    String host,
  ) async {
    final dohResults = await _queryDohInParallel(host);
    if (dohResults.isEmpty) {
      return const [];
    }

    // If any DoH server points to a non-zaimanhua CNAME (e.g., *.volcgslb.com),
    // follow that CNAME via system DNS first for domestic CDN edge affinity.
    for (final result in dohResults) {
      for (final cname in result.cnames) {
        if (!isZaimanhuaHost(cname)) {
          final cnameResolved = await _resolveViaCname(
            originalHost: host,
            cnameTarget: cname,
          );
          if (cnameResolved.isNotEmpty) {
            return cnameResolved;
          }
        }
      }
    }

    final candidates = _rankAddresses(dohResults);
    if (candidates.isEmpty) {
      return const [];
    }

    return _filterTlsVerified(candidates, host);
  }

  Future<List<InternetAddress>> _resolveFromFallbackMap(String host) async {
    final fallbackStrings = fallbackOriginIps[host];
    if (fallbackStrings == null || fallbackStrings.isEmpty) {
      return const [];
    }

    final candidates = <InternetAddress>[];
    for (final raw in fallbackStrings) {
      final parsed = InternetAddress.tryParse(raw);
      if (parsed != null) {
        candidates.add(parsed);
      }
    }
    if (candidates.isEmpty) {
      return const [];
    }

    final verified = await _filterTlsVerified(candidates, host);
    return verified.isNotEmpty ? verified : candidates;
  }

  Future<List<DohQueryResult>> _queryDohInParallel(String queryHost) async {
    final responses = await Future.wait(
      dohEndpoints.map((endpoint) async {
        try {
          return await _dohFetcher(endpoint, queryHost);
        } catch (_) {
          return null;
        }
      }),
    );
    return responses.whereType<DohQueryResult>().toList();
  }

  /// Ranks IPv4 candidates by vote frequency across DoH providers, breaking
  /// ties by provider order (DNSPod endpoints are listed before AliDNS).
  List<InternetAddress> _rankAddresses(List<DohQueryResult> results) {
    final counts = <String, int>{};
    final firstOrder = <String, int>{};
    final addressMap = <String, InternetAddress>{};
    var order = 0;

    for (final result in results) {
      for (final addr in result.addresses) {
        final key = addr.address;
        addressMap.putIfAbsent(key, () => addr);
        firstOrder.putIfAbsent(key, () => order++);
        counts[key] = (counts[key] ?? 0) + 1;
      }
    }

    final keys = addressMap.keys.toList()
      ..sort((a, b) {
        final cmp = (counts[b] ?? 0).compareTo(counts[a] ?? 0);
        if (cmp != 0) return cmp;
        return (firstOrder[a] ?? 0).compareTo(firstOrder[b] ?? 0);
      });

    return keys.map((k) => addressMap[k]!).toList();
  }

  Future<List<InternetAddress>> _filterTlsVerified(
    List<InternetAddress> candidates,
    String targetHost,
  ) async {
    if (candidates.isEmpty) return const [];

    final checks = await Future.wait(
      candidates.map((ip) async {
        try {
          final ok = await _tlsVerifier(ip, targetHost, 443);
          return ok ? ip : null;
        } catch (_) {
          return null;
        }
      }),
    );

    return checks.whereType<InternetAddress>().toList();
  }

  Future<List<InternetAddress>> _safeSystemLookup(String host) async {
    try {
      final result = await _systemLookup(host);
      final ipv4 = <InternetAddress>[];
      final seen = <String>{};
      for (final addr in result) {
        if (addr.type == InternetAddressType.IPv4 &&
            seen.add(addr.address)) {
          ipv4.add(addr);
        }
      }
      return ipv4;
    } catch (_) {
      return const [];
    }
  }

  static Future<List<InternetAddress>> _defaultSystemLookup(String host) {
    return InternetAddress.lookup(host, type: InternetAddressType.IPv4);
  }

  static Future<DohQueryResult?> _defaultDohFetcher(
    Uri endpoint,
    String host,
  ) async {
    // Use an isolated HttpClient with default HttpOverrides so DoH traffic
    // never re-enters ZaimanhuaHttpOverrides.
    final client = HttpOverrides.runWithHttpOverrides(
      () => HttpClient()..connectionTimeout = _dohTimeout,
      _DirectHttpOverrides(),
    );
    try {
      final uri = endpoint.replace(
        queryParameters: {'name': host, 'type': 'A'},
      );
      final request = await client.getUrl(uri).timeout(_dohTimeout);
      request.headers.set(HttpHeaders.acceptHeader, 'application/dns-json');
      final response = await request.close().timeout(_dohTimeout);
      if (response.statusCode != HttpStatus.ok) {
        return null;
      }
      final body = await utf8.decodeStream(response).timeout(_dohTimeout);
      return parseDohJson(body);
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  static Future<bool> _defaultTlsVerifier(
    InternetAddress address,
    String host,
    int port,
  ) async {
    Socket? rawSocket;
    SecureSocket? secureSocket;
    try {
      rawSocket = await Socket.connect(
        address,
        port,
        timeout: _tlsProbeTimeout,
      );
      secureSocket = await SecureSocket.secure(
        rawSocket,
        host: host,
      ).timeout(_tlsProbeTimeout);
      rawSocket = null;
      return true;
    } catch (_) {
      return false;
    } finally {
      try {
        await secureSocket?.close();
      } catch (_) {}
      secureSocket?.destroy();
      rawSocket?.destroy();
    }
  }
}

/// Default [HttpOverrides] used internally to bypass [ZaimanhuaHttpOverrides].
class _DirectHttpOverrides extends HttpOverrides {}

/// Global [HttpOverrides] routing all `*.zaimanhua.com` connections through
/// [ZaimanhuaDnsResolver] while leaving proxies and other domains untouched.
class ZaimanhuaHttpOverrides extends HttpOverrides {
  final ZaimanhuaDnsResolver resolver;
  final bool Function() isEnabled;

  ZaimanhuaHttpOverrides({
    required this.resolver,
    required this.isEnabled,
  });

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    client.connectionFactory = (Uri url, String? proxyHost, int? proxyPort) {
      return _connect(url, proxyHost, proxyPort, context);
    };
    return client;
  }

  Future<ConnectionTask<Socket>> _connect(
    Uri url,
    String? proxyHost,
    int? proxyPort,
    SecurityContext? context,
  ) async {
    if (proxyHost != null && proxyPort != null) {
      return Socket.startConnect(proxyHost, proxyPort);
    }

    final port = url.hasPort
        ? url.port
        : (url.scheme == 'https' ? 443 : 80);
    final isHttps = url.scheme == 'https';

    if (!isEnabled() || !ZaimanhuaDnsResolver.isZaimanhuaHost(url.host)) {
      if (isHttps) {
        return SecureSocket.startConnect(url.host, port, context: context);
      }
      return Socket.startConnect(url.host, port);
    }

    var cancelled = false;
    Socket? activeRawSocket;

    Future<Socket> openSocket() async {
      final addresses = await resolver.resolve(url.host);
      if (addresses.isEmpty) {
        throw SocketException('Failed to resolve ${url.host}');
      }

      Object? lastError;
      for (final ip in addresses) {
        if (cancelled) {
          throw const SocketException('Connection attempt cancelled');
        }
        Socket? raw;
        try {
          raw = await Socket.connect(
            ip,
            port,
            timeout: const Duration(seconds: 10),
          );
          activeRawSocket = raw;
          if (cancelled) {
            raw.destroy();
            throw const SocketException('Connection attempt cancelled');
          }
          if (!isHttps) {
            activeRawSocket = null;
            return raw;
          }
          final secure = await SecureSocket.secure(
            raw,
            host: url.host,
            context: context,
          );
          activeRawSocket = null;
          return secure;
        } catch (e) {
          lastError = e;
          raw?.destroy();
          activeRawSocket = null;
        }
      }

      // All cached/resolved IPs failed; evict cache once so the next request
      // performs a fresh lookup.
      resolver.invalidate(url.host);
      if (lastError != null) {
        throw lastError;
      }
      throw SocketException('Failed to connect to ${url.host}');
    }

    return ConnectionTask.fromSocket(
      openSocket(),
      () {
        cancelled = true;
        activeRawSocket?.destroy();
        activeRawSocket = null;
      },
    );
  }
}
