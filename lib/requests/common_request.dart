import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:zai_m3e/app/utils.dart';
import 'package:zai_m3e/models/version_model.dart';

/// 通用的请求
class CommonRequest {
  static const String _repoOwner = 'chinaozy';
  static const String _repoName = 'ZAI_M3E';
  static const String _releasesUrl =
      'https://github.com/$_repoOwner/$_repoName/releases';
  static const String githubLatestReleaseUrl =
      'https://api.github.com/repos/$_repoOwner/$_repoName/releases/latest';
  static const List<String> githubProxyPrefixes = <String>[
    'https://gh-proxy.com/',
    'https://gh-proxy.org/',
    'https://cdn.gh-proxy.org/',
  ];

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 5),
    ),
  );

  static String buildProxiedUrl(String proxyPrefix, String targetUrl) {
    final prefix = proxyPrefix.endsWith('/') ? proxyPrefix : '$proxyPrefix/';
    return '$prefix$targetUrl';
  }

  @visibleForTesting
  static Future<VersionModel> runCheckUpdateWithFallbacks(
    List<Future<VersionModel> Function()> fetchers,
  ) async {
    assert(fetchers.isNotEmpty);
    Object? lastError;
    StackTrace? lastStack;
    for (final fetcher in fetchers) {
      try {
        return await fetcher();
      } catch (e, s) {
        lastError = e;
        lastStack = s;
      }
    }
    Error.throwWithStackTrace(
      lastError ?? StateError('No update fetcher available'),
      lastStack ?? StackTrace.current,
    );
  }

  Future<VersionModel> checkUpdate() {
    // 优先直连 GitHub Releases API，失败后依次回退至反代源
    return runCheckUpdateWithFallbacks([
      () => checkUpdateGitHubRelease(),
      for (final proxy in githubProxyPrefixes)
        () => checkUpdateGitHubRelease(proxyPrefix: proxy),
    ]);
  }

  /// 通过 GitHub Releases API（支持反代前缀）检查最新版本
  Future<VersionModel> checkUpdateGitHubRelease({String? proxyPrefix}) async {
    final url = proxyPrefix == null
        ? githubLatestReleaseUrl
        : buildProxiedUrl(proxyPrefix, githubLatestReleaseUrl);
    final result = await _dio.get(
      url,
      options: Options(
        headers: const {
          'Accept': 'application/vnd.github+json',
        },
        responseType: ResponseType.plain,
      ),
    );
    return parseGitHubRelease(result.data);
  }

  static Map<String, dynamic> _decodeJsonMap(dynamic data) {
    final decoded = data is String ? jsonDecode(data) : data;
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    if (decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }
    throw const FormatException('Invalid version JSON payload');
  }

  static VersionModel parseVersionJson(dynamic data) {
    return VersionModel.fromJson(_decodeJsonMap(data));
  }

  static VersionModel parseGitHubRelease(dynamic data) {
    final map = _decodeJsonMap(data);
    final rawTag = (map['tag_name'] ?? '').toString().trim();
    if (rawTag.isEmpty) {
      throw const FormatException('Missing tag_name in release payload');
    }
    final version = rawTag.startsWith('v') || rawTag.startsWith('V')
        ? rawTag.substring(1)
        : rawTag;
    final body = (map['body'] ?? '').toString().trim();
    final htmlUrl = (map['html_url'] ?? '').toString().trim();
    return VersionModel(
      version: version,
      versionNum: Utils.parseVersion(version),
      versionDesc: body.isNotEmpty ? body : '发现新版本',
      downloadUrl: htmlUrl.isNotEmpty ? htmlUrl : _releasesUrl,
    );
  }
}
