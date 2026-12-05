import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:zai_m3e/app/log.dart';
import 'package:zai_m3e/requests/comic_request.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/routes/deep_link_resolver.dart';

/// 处理来自系统 `m.zaimanhua.com` 分享链接的深度链接跳转服务
class DeepLinkService {
  DeepLinkService._();

  static final DeepLinkService instance = DeepLinkService._();
  static const MethodChannel _channel = MethodChannel('zai_x/deep_link');

  bool _initialized = false;
  String? _pendingUrl;
  String? _lastHandledUrl;
  DateTime? _lastHandledAt;

  Future<void> init() async {
    if (_initialized) {
      return;
    }
    _initialized = true;

    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onLink') {
        final link = call.arguments?.toString() ?? '';
        if (link.isNotEmpty) {
          await handleUrl(link);
        }
      }
    });

    try {
      final initialLink = await _channel.invokeMethod<String>('getInitialLink');
      if (initialLink != null && initialLink.isNotEmpty) {
        if (AppNavigator.subNavigatorKey?.currentState != null) {
          await handleUrl(initialLink);
        } else {
          _pendingUrl = initialLink;
        }
      }
    } on MissingPluginException {
      // Running on non-Android platforms or inside unit tests.
    } catch (e) {
      Log.logPrint(e);
    }
  }

  Future<void> consumePendingLink() async {
    final pending = _pendingUrl;
    if (pending == null || pending.isEmpty) {
      return;
    }
    _pendingUrl = null;
    await handleUrl(pending);
  }

  Future<void> handleUrl(String rawUrl) async {
    final normalized = rawUrl.trim();
    if (normalized.isEmpty) {
      return;
    }

    if (AppNavigator.subNavigatorKey?.currentState == null) {
      _pendingUrl = normalized;
      return;
    }

    final now = DateTime.now();
    if (_lastHandledUrl == normalized &&
        _lastHandledAt != null &&
        now.difference(_lastHandledAt!) < const Duration(milliseconds: 800)) {
      return;
    }
    _lastHandledUrl = normalized;
    _lastHandledAt = now;

    final target = DeepLinkResolver.resolve(normalized);
    if (target == null) {
      return;
    }

    _popRootOverlaysToContent();

    switch (target.type) {
      case DeepLinkTargetType.comicById:
      case DeepLinkTargetType.novelById:
      case DeepLinkTargetType.comicByPy:
        await openInAppTarget(target);
      case DeepLinkTargetType.newsById:
        AppNavigator.toNewsDetail(url: '', newsId: target.id!);
      case DeepLinkTargetType.webFallback:
        AppNavigator.toWebView(target.url!);
    }
  }

  Future<bool> openInAppTarget(DeepLinkTarget target) async {
    switch (target.type) {
      case DeepLinkTargetType.comicById:
        AppNavigator.toComicDetail(target.id!);
        return true;
      case DeepLinkTargetType.novelById:
        AppNavigator.toNovelDetail(target.id!);
        return true;
      case DeepLinkTargetType.comicByPy:
        await _openComicByPy(target.comicPy!);
        return true;
      case DeepLinkTargetType.newsById:
      case DeepLinkTargetType.webFallback:
        return false;
    }
  }

  void _popRootOverlaysToContent() {
    final rootCtx = Get.context;
    if (rootCtx == null) {
      return;
    }
    while (AppNavigator.hasRootOverlay && Navigator.canPop(rootCtx)) {
      Get.back();
    }
  }

  Future<void> _openComicByPy(String comicPy) async {
    try {
      SmartDialog.showLoading(msg: '正在解析漫画...');
      final comicId = await ComicRequest().resolveComicIdByPy(comicPy);
      SmartDialog.dismiss(status: SmartStatus.loading);
      if (comicId != null && comicId > 0) {
        AppNavigator.toComicDetail(comicId);
      } else {
        SmartDialog.showToast('未找到对应漫画');
      }
    } catch (e) {
      SmartDialog.dismiss(status: SmartStatus.loading);
      SmartDialog.showToast('打开链接失败：$e');
    }
  }
}
