import 'dart:io';

import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/modules/news/detail/news_detail_controller.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/status/app_error_widget.dart';
import 'package:zai_m3e/widgets/status/app_loadding_widget.dart';

class NewsDetailPage extends StatelessWidget {
  final String newsUrl;
  final int newsId;
  final String title;
  final NewsDetailController controller;
  NewsDetailPage({
    required this.newsUrl,
    this.title = "资讯详情",
    required this.newsId,
    super.key,
  }) : controller = Get.put(
          NewsDetailController(id: newsId, newsUrl: newsUrl, title: title),
          tag: DateTime.now().millisecondsSinceEpoch.toString(),
        );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Obx(() => Text(controller.newsTitle.value)),
        actions: [
          IconButton(
            onPressed: controller.share,
            icon: const Icon(Remix.share_box_line),
          ),
        ],
      ),
      body: Stack(
        children: [
          (Platform.isAndroid || Platform.isIOS)
              ? Obx(
                  () => Offstage(
                    offstage: controller.pageLoadding.value,
                    child: WebViewWidget(
                      controller: controller.webViewController!,
                    ),
                  ),
                )
              : buildHtml(context),
          Obx(
            () => Offstage(
              offstage: !controller.pageLoadding.value,
              child: const AppLoaddingWidget(),
            ),
          ),
          Obx(
            () => Offstage(
              offstage: !controller.pageError.value,
              child: AppErrorWidget(
                errorMsg: controller.errorMsg.value,
                onRefresh: controller.refershContent,
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16 + AppStyle.bottomBarHeight,
            child: Center(
              child: M3EHorizontalFloatingToolbar(
                expanded: true,
                content: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Obx(
                      () => M3EButton.icon(
                        style: M3EButtonStyle.text,
                        size: M3EButtonSize.sm,
                        onPressed: controller.comment,
                        icon: const Icon(Remix.chat_2_line, size: 18),
                        label: Text(controller.commentAmount > 0
                            ? "${controller.commentAmount}"
                            : "评论"),
                      ),
                    ),
                    M3EButton.icon(
                      style: M3EButtonStyle.text,
                      size: M3EButtonSize.sm,
                      onPressed: controller.showSettings,
                      icon: const Icon(Remix.settings_line, size: 18),
                      label: const Text("设置"),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildHtml(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Obx(
      () => ListView(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 92 + AppStyle.bottomBarHeight),
        children: [
          Text(
            controller.title,
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
          ),
          AppStyle.vGap8,
          Text(
            "${controller.author.value}  ·  ${controller.src.value}  ·  ${controller.time.value}",
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          AppStyle.vGap12,
          HtmlWidget(
            controller.htmlContent.value,
            textStyle: textTheme.bodyLarge?.copyWith(
              fontSize: controller.settings.newsFontSize.value.toDouble(),
              color: colorScheme.onSurface,
            ),
            customWidgetBuilder: (e) {
              if (e.localName == "img") {
                var imgSrc = e.attributes["src"];
                imgSrc ??= e.attributes["data-original"];
                return GestureDetector(
                  child: NetImage(
                    imgSrc!,
                    borderRadius: 12,
                  ),
                  onTap: () {
                    controller.showImageView(imgSrc ?? "");
                  },
                );
              }

              return null;
            },
            onTapUrl: controller.onTapUrl,
          ),
        ],
      ),
    );
  }
}
