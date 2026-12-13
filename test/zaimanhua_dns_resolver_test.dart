import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zai_m3e/services/zaimanhua_dns_resolver.dart';

void main() {
  group('ZaimanhuaDnsResolver.isZaimanhuaHost', () {
    test('matches apex and subdomains case-insensitively with trailing dot', () {
      expect(ZaimanhuaDnsResolver.isZaimanhuaHost('zaimanhua.com'), isTrue);
      expect(ZaimanhuaDnsResolver.isZaimanhuaHost('V4API.ZAIMANHUA.COM.'), isTrue);
      expect(ZaimanhuaDnsResolver.isZaimanhuaHost('images.zaimanhua.com'), isTrue);
      expect(ZaimanhuaDnsResolver.isZaimanhuaHost('notzaimanhua.com'), isFalse);
      expect(ZaimanhuaDnsResolver.isZaimanhuaHost('zaimanhua.com.evil.org'), isFalse);
      expect(ZaimanhuaDnsResolver.isZaimanhuaHost(''), isFalse);
    });
  });

  group('ZaimanhuaDnsResolver.parseDohJson', () {
    test('parses IPv4 A and CNAME records while ignoring AAAA and invalid entries', () {
      final body = jsonEncode({
        'Status': 0,
        'Answer': [
          {'name': 'images.zaimanhua.com.', 'type': 5, 'TTL': 600, 'data': 'images.zaimanhua.com.volcgslb-mlt.com.'},
          {'name': 'images.zaimanhua.com.volcgslb-mlt.com.', 'type': 28, 'TTL': 120, 'data': '2001::b92d:639'},
          {'name': 'images.zaimanhua.com.volcgslb-mlt.com.', 'type': 1, 'TTL': 30, 'data': '112.90.90.220'},
          {'name': 'images.zaimanhua.com.volcgslb-mlt.com.', 'type': 1, 'TTL': 30, 'data': '112.90.90.220'},
          {'name': 'images.zaimanhua.com.volcgslb-mlt.com.', 'type': 1, 'TTL': 60, 'data': 'not-an-ip'},
        ],
      });

      final result = ZaimanhuaDnsResolver.parseDohJson(body);
      expect(result.cnames, ['images.zaimanhua.com.volcgslb-mlt.com']);
      expect(result.addresses.map((e) => e.address).toList(), ['112.90.90.220']);
      expect(result.minTtlSeconds, 30);
    });

    test('returns empty result on non-zero DNS Status', () {
      final body = jsonEncode({'Status': 2, 'Answer': []});
      final result = ZaimanhuaDnsResolver.parseDohJson(body);
      expect(result.addresses, isEmpty);
      expect(result.cnames, isEmpty);
    });
  });

  group('ZaimanhuaDnsResolver.resolve', () {
    test('resolves known CDN CNAME via system DNS first and filters TLS-failed IPs', () async {
      final queriedSystemHosts = <String>[];
      var dohCalls = 0;

      final resolver = ZaimanhuaDnsResolver(
        systemLookup: (host) async {
          queriedSystemHosts.add(host);
          if (host == 'images.zaimanhua.com.volcgslb-mlt.com') {
            return [
              InternetAddress('121.194.9.204'),
              InternetAddress('121.194.9.205'),
            ];
          }
          return [];
        },
        dohFetcher: (endpoint, host) async {
          dohCalls++;
          return null;
        },
        tlsVerifier: (ip, host, port) async {
          expect(host, 'images.zaimanhua.com');
          return ip.address == '121.194.9.205';
        },
      );

      final ips = await resolver.resolve('images.zaimanhua.com');
      expect(queriedSystemHosts, ['images.zaimanhua.com.volcgslb-mlt.com']);
      expect(dohCalls, 0);
      expect(ips.map((e) => e.address).toList(), ['121.194.9.205']);
    });

    test('falls back to DoH on CNAME target when system lookup fails', () async {
      final dohHosts = <String>[];

      final resolver = ZaimanhuaDnsResolver(
        systemLookup: (host) async => throw const SocketException('dns failure'),
        dohFetcher: (endpoint, host) async {
          dohHosts.add(host);
          if (endpoint.host == '1.12.12.12' &&
              host == 'images.zaimanhua.com.volcgslb-mlt.com') {
            return DohQueryResult(
              addresses: [InternetAddress('112.90.90.220')],
            );
          }
          return null;
        },
        tlsVerifier: (ip, host, port) async =>
            host == 'images.zaimanhua.com' && ip.address == '112.90.90.220',
      );

      final ips = await resolver.resolve('images.zaimanhua.com');
      expect(dohHosts.toSet(), {'images.zaimanhua.com.volcgslb-mlt.com'});
      expect(ips.map((e) => e.address).toList(), ['112.90.90.220']);
    });

    test('rejects poisoned DoH IP via TLS verifier and picks verified IP', () async {
      final resolver = ZaimanhuaDnsResolver(
        systemLookup: (host) async => [InternetAddress('128.242.240.85')],
        dohFetcher: (endpoint, host) async {
          if (endpoint.host == '223.5.5.5') {
            return DohQueryResult(
              addresses: [InternetAddress('173.244.217.42')],
            );
          }
          if (endpoint.host == '1.12.12.12') {
            return DohQueryResult(
              addresses: [InternetAddress('180.184.48.126')],
            );
          }
          return const DohQueryResult();
        },
        tlsVerifier: (ip, host, port) async =>
            host == 'v4api.zaimanhua.com' && ip.address == '180.184.48.126',
      );

      final ips = await resolver.resolve('v4api.zaimanhua.com');
      expect(ips.map((e) => e.address).toList(), ['180.184.48.126']);
    });

    test('follows dynamic CNAME discovered by DoH for unlisted subdomain', () async {
      final resolver = ZaimanhuaDnsResolver(
        systemLookup: (host) async {
          if (host == 'newsub.zaimanhua.com.volcgslb.com') {
            return [InternetAddress('58.205.220.253')];
          }
          return [];
        },
        dohFetcher: (endpoint, host) async {
          if (endpoint.host == '1.12.12.12' && host == 'newsub.zaimanhua.com') {
            return DohQueryResult(
              cnames: ['newsub.zaimanhua.com.volcgslb.com'],
              addresses: [InternetAddress('112.90.211.229')],
            );
          }
          return null;
        },
        tlsVerifier: (ip, host, port) async =>
            host == 'newsub.zaimanhua.com' && ip.address == '58.205.220.253',
      );

      final ips = await resolver.resolve('newsub.zaimanhua.com');
      expect(ips.map((e) => e.address).toList(), ['58.205.220.253']);
    });

    test('falls back to built-in Volcano Engine origin IP when DoH fails', () async {
      final resolver = ZaimanhuaDnsResolver(
        systemLookup: (host) async => [InternetAddress('128.242.240.85')],
        dohFetcher: (endpoint, host) async => null,
        tlsVerifier: (ip, host, port) async =>
            host == 'v4api.zaimanhua.com' && ip.address == '180.184.48.126',
      );

      final ips = await resolver.resolve('v4api.zaimanhua.com');
      expect(ips.map((e) => e.address).toList(), ['180.184.48.126']);
    });

    test('caches resolved IPs, deduplicates in-flight lookups, and supports invalidate', () async {
      var now = DateTime(2026, 12, 13, 18, 0, 0);
      var dohCount = 0;

      final resolver = ZaimanhuaDnsResolver(
        systemLookup: (host) async => [],
        dohFetcher: (endpoint, host) async {
          if (endpoint.host == '1.12.12.12') {
            dohCount++;
            await Future<void>.delayed(const Duration(milliseconds: 20));
            return DohQueryResult(
              addresses: [InternetAddress('180.184.48.126')],
            );
          }
          return null;
        },
        tlsVerifier: (ip, host, port) async => true,
        nowProvider: () => now,
      );

      // Concurrent calls deduplicate into a single DoH round.
      final results = await Future.wait([
        resolver.resolve('v4api.zaimanhua.com'),
        resolver.resolve('v4api.zaimanhua.com'),
      ]);
      expect(results[0].single.address, '180.184.48.126');
      expect(results[1].single.address, '180.184.48.126');
      expect(dohCount, 1);

      // Cached hit within TTL.
      await resolver.resolve('v4api.zaimanhua.com');
      expect(dohCount, 1);

      // Invalidating triggers fresh lookup.
      resolver.invalidate('v4api.zaimanhua.com');
      await resolver.resolve('v4api.zaimanhua.com');
      expect(dohCount, 2);

      // Expired TTL triggers fresh lookup.
      now = now.add(const Duration(minutes: 11));
      await resolver.resolve('v4api.zaimanhua.com');
      expect(dohCount, 3);
    });
  });
}
