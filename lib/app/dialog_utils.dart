import 'dart:io';

import 'package:extended_image/extended_image.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/utils.dart';

/// 桌面端也允许用鼠标拖动滚动（PageView 默认不支持鼠标拖拽）
class _MouseScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.stylus,
        PointerDeviceKind.invertedStylus,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.mouse,
      };
}

class DialogUtils {
  /// 使用 `material_ui` 的 [showDialog] 显示弹窗，避免旧版 `Get.dialog` 依赖已废弃的 `MaterialLocalizations`
  static Future<T?> showAppDialog<T>(
    Widget dialog, {
    bool barrierDismissible = true,
    Color? barrierColor,
    bool useSafeArea = true,
  }) {
    final context = Get.overlayContext ?? Get.context;
    if (context == null) {
      return Future<T?>.value(null);
    }
    return showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierColor: barrierColor,
      useSafeArea: useSafeArea,
      builder: (_) => dialog,
    );
  }

  /// 提示弹窗
  static Future<bool> showAlertDialog(
    String content, {
    String title = '',
    String confirm = '',
    String cancel = '',
    bool selectable = false,
    bool barrierDismissible = true,
    List<Widget>? actions,
  }) async {
    var result = await showAppDialog(
      Builder(
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: AppStyle.radius28),
          title: title.isEmpty ? null : Text(title),
          content: Container(
            constraints: const BoxConstraints(
              maxHeight: 400,
              maxWidth: 500,
            ),
            child: SingleChildScrollView(
              child: Padding(
                padding: AppStyle.edgeInsetsV8,
                child: selectable
                    ? SelectableText(
                        content,
                        scrollPhysics: const NeverScrollableScrollPhysics(),
                      )
                    : Text(content),
              ),
            ),
          ),
          actions: [
            M3EButton(
              style: M3EButtonStyle.text,
              size: M3EButtonSize.sm,
              onPressed: () => Get.back(result: false),
              child: Text(cancel.isEmpty ? "取消" : cancel),
            ),
            M3EButton(
              style: M3EButtonStyle.filled,
              size: M3EButtonSize.sm,
              onPressed: () => Get.back(result: true),
              child: Text(confirm.isEmpty ? "确定" : confirm),
            ),
            ...?actions,
          ],
        ),
      ),
      barrierDismissible: barrierDismissible,
    );
    return result ?? false;
  }

  /// 提示弹窗
  static Future<bool> showMessageDialog(String content,
      {String title = '', String confirm = '', bool selectable = false}) async {
    var result = await showAppDialog(
      Builder(
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: AppStyle.radius28),
          title: title.isEmpty ? null : Text(title),
          content: Padding(
            padding: AppStyle.edgeInsetsV8,
            child: selectable
                ? SelectableText(
                    content,
                    scrollPhysics: const NeverScrollableScrollPhysics(),
                  )
                : Text(content),
          ),
          actions: [
            M3EButton(
              style: M3EButtonStyle.filled,
              size: M3EButtonSize.sm,
              onPressed: () => Get.back(result: true),
              child: Text(confirm.isEmpty ? "确定" : confirm),
            ),
          ],
        ),
      ),
    );
    return result ?? false;
  }

  /// 文本编辑的弹窗
  static Future<String?> showEditTextDialog(String content,
      {String title = '',
      String? hintText,
      String confirm = '',
      String cancel = ''}) async {
    final TextEditingController textEditingController =
        TextEditingController(text: content);
    var result = await showAppDialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppStyle.radius28),
        title: Text(title),
        content: Padding(
          padding: AppStyle.edgeInsetsT12,
          child: TextField(
            controller: textEditingController,
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              hintText: hintText ?? title,
            ),
            autofocus: true,
          ),
        ),
        actions: [
          M3EButton(
            style: M3EButtonStyle.text,
            size: M3EButtonSize.sm,
            onPressed: Get.back,
            child: Text(cancel.isEmpty ? "取消" : cancel),
          ),
          M3EButton(
            style: M3EButtonStyle.filled,
            size: M3EButtonSize.sm,
            onPressed: () {
              Get.back(result: textEditingController.text);
            },
            child: Text(confirm.isEmpty ? "确定" : confirm),
          ),
        ],
      ),
    );
    return result;
  }

  static Future<T?> showOptionDialog<T>(
    List<T> contents,
    T value, {
    String title = '',
  }) async {
    var result = await showAppDialog(
      Builder(
        builder: (context) {
          final colorScheme = Theme.of(context).colorScheme;
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: AppStyle.radius28),
            title: Text(title),
            contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            content: SingleChildScrollView(
              child: M3ESegmentedColumn(
                outerRadius: 20,
                innerRadius: 4,
                gap: 3,
                padding: EdgeInsets.zero,
                onTap: (idx) => Get.back(result: contents[idx]),
                children: contents.map((e) {
                  final selected = e == value;
                  return M3EListItem(
                    headline: Text(e.toString()),
                    trailing: selected
                        ? Icon(Icons.check_circle, color: colorScheme.primary)
                        : Icon(
                            Icons.radio_button_unchecked,
                            color: colorScheme.onSurfaceVariant,
                          ),
                  );
                }).toList(),
              ),
            ),
          );
        },
      ),
    );
    return result;
  }

  static void showStatement() async {
    var text = await rootBundle.loadString("assets/statement.txt");

    showAlertDialog(
      text,
      selectable: true,
      title: "免责声明",
      confirm: "已阅读并同意",
      cancel: "退出",
      barrierDismissible: false,
    ).then((value) {
      if (!value) {
        exit(0);
      }
    });
  }

  static Future<T?> showMapOptionDialog<T>(
    Map<T, String> contents,
    T value, {
    String title = '',
  }) async {
    final entries = contents.entries.toList();
    var result = await showAppDialog(
      Builder(
        builder: (context) {
          final colorScheme = Theme.of(context).colorScheme;
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: AppStyle.radius28),
            title: Text(title),
            contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            content: SingleChildScrollView(
              child: M3ESegmentedColumn(
                outerRadius: 20,
                innerRadius: 4,
                gap: 3,
                padding: EdgeInsets.zero,
                onTap: (idx) => Get.back(result: entries[idx].key),
                children: entries.map((entry) {
                  final selected = entry.key == value;
                  return M3EListItem(
                    headline: Text(entry.value.tr),
                    trailing: selected
                        ? Icon(Icons.check_circle, color: colorScheme.primary)
                        : Icon(
                            Icons.radio_button_unchecked,
                            color: colorScheme.onSurfaceVariant,
                          ),
                  );
                }).toList(),
              ),
            ),
          );
        },
      ),
    );
    return result;
  }

  static void showImageViewer(int initIndex, List<String> images) {
    var index = initIndex.obs;
    final pageController = PageController(initialPage: index.value);
    showAppDialog(
      Scaffold(
        backgroundColor: Colors.black87,
        body: Stack(
          children: [
            ScrollConfiguration(
              behavior: _MouseScrollBehavior(),
              child: PhotoViewGallery.builder(
                itemCount: images.length,
                builder: (_, i) {
                  if (images[i].startsWith("http")) {
                    return PhotoViewGalleryPageOptions(
                      filterQuality: FilterQuality.high,
                      imageProvider: ExtendedNetworkImageProvider(
                        images[i],
                        cache: true,
                        headers: const {
                          'Referer': "http://www.zaimanhua.com/",
                        },
                      ),
                      onTapUp: ((context, details, controllerValue) =>
                          Get.back()),
                    );
                  } else {
                    return PhotoViewGalleryPageOptions(
                      filterQuality: FilterQuality.high,
                      imageProvider: ExtendedMemoryImageProvider(
                        File(images[i]).readAsBytesSync(),
                      ),
                      onTapUp: ((context, details, controllerValue) =>
                          Get.back()),
                    );
                  }
                },
                loadingBuilder: (context, event) => const Center(
                  child: M3EContainedLoadingIndicator(),
                ),
                pageController: pageController,
                onPageChanged: ((i) {
                  index.value = i;
                }),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 16 + AppStyle.bottomBarHeight,
              child: Center(
                child: M3EHorizontalFloatingToolbar(
                  expanded: true,
                  content: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: AppStyle.edgeInsetsH12,
                        child: Obx(
                          () => Text(
                            "${index.value + 1} / ${images.length}",
                          ),
                        ),
                      ),
                      M3EButton.icon(
                        style: M3EButtonStyle.tonal,
                        size: M3EButtonSize.xs,
                        onPressed: () {
                          Utils.saveImage(images[index.value]);
                        },
                        icon: const Icon(Remix.download_2_line, size: 16),
                        label: const Text("保存"),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
