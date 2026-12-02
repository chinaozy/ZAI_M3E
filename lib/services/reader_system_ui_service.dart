import 'dart:io';

import 'package:flutter/services.dart';

/// 阅读器系统栏控制服务
///
/// 在 Android 上通过 WindowInsetsControllerCompat 仅隐藏/显示状态栏，
/// 保持 edge-to-edge 与导航栏不变，避免 SystemUiMode.immersiveSticky 触发
/// 已废弃的 setSystemUiVisibility 导致全屏降频或合成掉帧。
class ReaderSystemUiService {
  static const MethodChannel _channel = MethodChannel('zai_x/reader_system_ui');
  static bool? _lastHidden;

  static Future<void> setStatusBarHidden(bool hidden) async {
    if (_lastHidden == hidden) {
      return;
    }
    _lastHidden = hidden;

    if (Platform.isAndroid) {
      try {
        await _channel.invokeMethod<void>('setStatusBarHidden', hidden);
        return;
      } on MissingPluginException {
        // Fallback below if running without host channel (e.g., widget tests).
      } catch (_) {}
    }

    await SystemChrome.setEnabledSystemUIMode(
      hidden ? SystemUiMode.manual : SystemUiMode.edgeToEdge,
      overlays: hidden ? const [SystemUiOverlay.bottom] : SystemUiOverlay.values,
    );
  }
}
