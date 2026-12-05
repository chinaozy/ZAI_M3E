import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/app_color.dart';
import 'package:zai_m3e/app/controller/base_controller.dart';
import 'package:zai_m3e/app/log.dart';
import 'package:zai_m3e/routes/deep_link_resolver.dart';
import 'package:zai_m3e/services/app_settings_service.dart';
import 'package:zai_m3e/services/deep_link_service.dart';
import 'package:zai_m3e/services/user_service.dart';
import 'package:get/get.dart';

import 'package:webview_flutter/webview_flutter.dart';

class WebViewPageController extends BaseController {
  final String url;
  WebViewPageController(this.url);
  final WebViewController webViewController = WebViewController();
  var title = "加载中".obs;
  String? _lastInterceptedUrl;
  DateTime? _lastInterceptedAt;

  static const String _windowOpenShimScript = '''
(function() {
  try {
    if (window.__zaiWindowOpenPatched) return;
    window.__zaiWindowOpenPatched = true;
    window.open = function(u) {
      if (typeof u === 'string' && u.length > 0) {
        window.location.href = u;
      }
      return null;
    };
    document.addEventListener('click', function(e) {
      var el = e.target;
      while (el && el.tagName !== 'A') {
        el = el.parentElement;
      }
      if (el && el.href && el.target === '_blank') {
        e.preventDefault();
        window.location.href = el.href;
      }
    }, true);
  } catch (_) {}
})();
''';

  @override
  void onInit() {
    initWebView();
    super.onInit();
  }

  void initWebView() async {
    webViewController.setJavaScriptMode(JavaScriptMode.unrestricted);

    webViewController.setBackgroundColor(
        AppSettingsService.instance.isDarkMode
            ? Colors.black
            : AppColor.backgroundColor);
    webViewController.setNavigationDelegate(
      NavigationDelegate(
        onPageStarted: (String url) {
          pageLoadding.value = true;
        },
        onPageFinished: (String url) async {
          pageLoadding.value = false;
          title.value = (await webViewController.getTitle()) ?? "";
          try {
            await webViewController.runJavaScript(_windowOpenShimScript);
          } catch (_) {}
        },
        onUrlChange: (UrlChange change) async {
          final changedUrl = change.url;
          if (changedUrl == null || changedUrl.isEmpty) {
            return;
          }
          final target = DeepLinkResolver.resolveInAppDetail(changedUrl);
          if (target != null) {
            _interceptDetailTarget(changedUrl, target);
            if (await webViewController.canGoBack()) {
              await webViewController.goBack();
            }
          }
        },
        onNavigationRequest: (NavigationRequest request) {
          var uri = Uri.parse(request.url);
          Log.d(request.url);
          final detailTarget = DeepLinkResolver.resolveInAppDetail(request.url);
          if (detailTarget != null) {
            _interceptDetailTarget(request.url, detailTarget);
            return NavigationDecision.prevent;
          }
          if (uri.scheme == "https" || uri.scheme == "http") {
            return NavigationDecision.navigate;
          }

          return NavigationDecision.prevent;
        },
      ),
    );
    webViewController.loadRequest(Uri.parse(url), headers: {
      "Cookie": UserService.instance.userProfile.value?.cookieVal ?? "",
    });

    /// TODO 无法加载Mixed Content
    /// 19年的问题了，Flutter还没解决...
    /// https://github.com/flutter/flutter/issues/43595
  }

  void _interceptDetailTarget(String rawUrl, DeepLinkTarget target) {
    final normalized = rawUrl.trim();
    final now = DateTime.now();
    if (_lastInterceptedUrl == normalized &&
        _lastInterceptedAt != null &&
        now.difference(_lastInterceptedAt!) <
            const Duration(milliseconds: 800)) {
      return;
    }
    _lastInterceptedUrl = normalized;
    _lastInterceptedAt = now;
    DeepLinkService.instance.openInAppTarget(target);
  }

  void refreshWeb() {
    webViewController.reload();
  }
}
