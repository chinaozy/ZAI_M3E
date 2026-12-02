import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:zai_m3e/app/utils.dart';
import 'package:zai_m3e/models/version_model.dart';

/// 通用的请求
class CommonRequest {
  static const String _repoOwner = 'chinaozy';
  static const String _repoName = 'ZAI_M3E';
  static const String _repoBranch = 'zaimanhua';
  static const String _releasesUrl =
      'https://github.com/$_repoOwner/$_repoName/releases';

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 8),
    ),
  );

  Future<VersionModel> checkUpdate() async {
    try {
      return await checkUpdateJsDelivr();
    } catch (_) {
      try {
        return await checkUpdateGitHubRaw();
      } catch (_) {
        return await checkUpdateGitHubRelease();
      }
    }
  }

  /// 通过 jsDelivr CDN 检查版本配置文件
  Future<VersionModel> checkUpdateJsDelivr() async {
    final result = await _dio.get(
      "https://cdn.jsdelivr.net/gh/$_repoOwner/$_repoName@$_repoBranch/document/app_version.json",
      queryParameters: {
        "ts": DateTime.now().millisecondsSinceEpoch,
      },
      options: Options(
        responseType: ResponseType.json,
      ),
    );
    return parseVersionJson(result.data);
  }

  /// 通过 GitHub Raw 检查版本配置文件
  Future<VersionModel> checkUpdateGitHubRaw() async {
    final result = await _dio.get(
      "https://raw.githubusercontent.com/$_repoOwner/$_repoName/$_repoBranch/document/app_version.json",
      queryParameters: {
        "ts": DateTime.now().millisecondsSinceEpoch,
      },
      options: Options(
        responseType: ResponseType.plain,
      ),
    );
    return parseVersionJson(result.data);
  }

  /// 兜底通过 GitHub Releases API 检查最新版本
  Future<VersionModel> checkUpdateGitHubRelease() async {
    final result = await _dio.get(
      "https://api.github.com/repos/$_repoOwner/$_repoName/releases/latest",
      options: Options(
        headers: const {
          'Accept': 'application/vnd.github+json',
        },
        responseType: ResponseType.json,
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
