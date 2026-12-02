import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_color.dart';
import 'package:zai_m3e/app/app_constant.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/dialog_utils.dart';
import 'package:zai_m3e/app/log.dart';
import 'package:zai_m3e/modules/novel/reader/novel_horizontal_reader.dart';
import 'package:zai_m3e/modules/novel/reader/novel_reader_controller.dart';
import 'package:zai_m3e/widgets/custom_header.dart';
import 'package:zai_m3e/widgets/local_image.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/status/app_error_widget.dart';
import 'package:zai_m3e/widgets/status/app_loadding_widget.dart';

class NovelReaderPage extends GetView<NovelReaderController> {
  const NovelReaderPage({super.key});

  Color get color =>
      AppColor.novelThemes[controller.settings.novelReaderTheme.value]!.last;

  TextStyle _statusTextStyle() => TextStyle(
        fontSize: 12,
        height: 1.0,
        color: color.withValues(alpha: .6),
      );

  String get _currentChapterName =>
      controller.chapters[controller.chapterIndex.value].chapterName;

  Widget _readerBody(Widget child) {
    return Platform.isWindows ? ExcludeSemantics(child: child) : child;
  }

  @override
  Widget build(BuildContext context) {
    final darkTheme = AppStyle.m3eDarkTheme;
    final colorScheme = darkTheme.colorScheme;
    final textTheme = darkTheme.textTheme;
    return KeyboardListener(
      onKeyEvent: (e) {
        if (e.runtimeType == KeyUpEvent) {
          controller.keyDown(e.logicalKey);
          Log.d(e.toString());
        }
      },
      focusNode: controller.focusNode,
      autofocus: true,
      child: Theme(
        data: darkTheme,
        child: Obx(
          () => Scaffold(
            resizeToAvoidBottomInset: false,
            backgroundColor: AppColor
                .novelThemes[controller.settings.novelReaderTheme.value]!.first,
            body: _readerBody(Stack(
              children: [
                Obx(
                  () => Offstage(
                    offstage: controller.content.value.isEmpty,
                    child: RepaintBoundary(
                      child: GestureDetector(
                        onTap: () {
                          controller.setShowControls();
                        },
                        child: controller.isPicture.value
                            ? buildPicture(colorScheme)
                            : (controller.direction.value ==
                                    ReaderDirection.kUpToDown
                                ? buildVertical(colorScheme)
                                : buildHorizontal(colorScheme)),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Row(
                    children: [
                      Expanded(
                        flex: 1,
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: () {
                            controller.leftHandMode
                                ? controller.nextPage()
                                : controller.forwardPage();
                          },
                          child: Container(
                            width: double.infinity,
                            height: double.infinity,
                            color: Colors.transparent,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 8,
                        child: Container(),
                      ),
                      Expanded(
                        flex: 1,
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: () {
                            controller.leftHandMode
                                ? controller.forwardPage()
                                : controller.nextPage();
                          },
                          child: Container(
                            width: double.infinity,
                            height: double.infinity,
                            color: Colors.transparent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Obx(
                  () => controller.pageLoadding.value
                      ? const AppLoaddingWidget()
                      : const SizedBox.shrink(),
                ),
                Obx(
                  () => Offstage(
                    offstage: !controller.pageError.value,
                    child: AppErrorWidget(
                      errorMsg: controller.errorMsg.value,
                      onRefresh: () => controller.loadContent(),
                    ),
                  ),
                ),
                buildBottomStatus(),
                //顶部
                Obx(
                  () => AnimatedPositioned(
                    top: controller.showControls.value
                        ? 0
                        : -(56 + AppStyle.statusBarHeight),
                    left: 0,
                    right: 0,
                    duration: controller.settings.eInkMode.value
                        ? Duration.zero
                        : const Duration(milliseconds: 160),
                    curve: Curves.easeOutCubic,
                    child: Container(
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHigh
                            .withValues(alpha: 0.94),
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(20),
                        ),
                      ),
                      height: 56 + AppStyle.statusBarHeight,
                      padding: EdgeInsets.only(
                        top: AppStyle.statusBarHeight,
                        left: 4,
                        right: 12,
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: Get.back,
                            icon: const Icon(Icons.arrow_back),
                          ),
                          AppStyle.hGap8,
                          Expanded(
                            child: Text(
                              controller.chapters[controller.chapterIndex.value]
                                  .chapterName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                //底部 M3E Seekbar + FloatingToolbar
                Obx(
                  () => AnimatedPositioned(
                    bottom: controller.showControls.value
                        ? 0
                        : -(150 + AppStyle.bottomBarHeight),
                    left: 0,
                    right: 0,
                    duration: controller.settings.eInkMode.value
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    child: Container(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        8,
                        16,
                        14 + AppStyle.bottomBarHeight,
                      ),
                      alignment: Alignment.center,
                      child: Container(
                        constraints: const BoxConstraints(
                          maxWidth: 520,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerHigh
                                    .withValues(alpha: 0.94),
                                borderRadius: AppStyle.radiusFull,
                              ),
                              child: buildSilderBar(colorScheme, textTheme),
                            ),
                            AppStyle.vGap8,
                            M3EHorizontalFloatingToolbar(
                              expanded: true,
                              content: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: "上一章",
                                      color: colorScheme.primary,
                                      onPressed: controller.forwardChapter,
                                      icon: const Icon(Remix.skip_back_line),
                                    ),
                                    M3EButton.icon(
                                      style: M3EButtonStyle.text,
                                      size: M3EButtonSize.xs,
                                      onPressed: controller.showMenu,
                                      icon: const Icon(Remix.file_list_line,
                                          size: 18),
                                      label: const Text("目录"),
                                    ),
                                    M3EButton.icon(
                                      style: M3EButtonStyle.text,
                                      size: M3EButtonSize.xs,
                                      onPressed: controller.showSettings,
                                      icon: const Icon(Remix.settings_line,
                                          size: 18),
                                      label: const Text("设置"),
                                    ),
                                    IconButton(
                                      tooltip: "下一章",
                                      color: colorScheme.primary,
                                      onPressed: controller.nextChapter,
                                      icon: const Icon(Remix.skip_forward_line),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            )),
          ),
        ),
      ),
    );
  }

  Widget buildHorizontal(ColorScheme colorScheme) {
    return EasyRefresh.builder(
      header: const M3ERefreshHeader(triggerOffset: 80),
      footer: const M3EReaderFooter(triggerOffset: 80),
      refreshOnStart: false,
      onRefresh: () async {
        controller.forwardChapter();
      },
      onLoad: () async {
        controller.nextChapter();
      },
      childBuilder: (context, physics) => Obx(
        () => NovelHorizontalReader(
          controller.content.value,
          chapterTitle: _currentChapterName,
          headerStyle: _statusTextStyle(),
          controller: controller.pageController,
          reverse: controller.direction.value == ReaderDirection.kRightToLeft,
          physics: physics,
          style: TextStyle(
            fontFamily: controller.settings.novelReaderFontFamily,
            fontSize: controller.settings.novelReaderFontSize.value.toDouble(),
            height: controller.settings.novelReaderLineSpacing.value,
            color: AppColor
                .novelThemes[controller.settings.novelReaderTheme.value]!.last,
          ),
          padding: AppStyle.edgeInsetsA12.copyWith(
            top: AppStyle.statusBarHeight + 12,
            bottom: (controller.settings.novelReaderShowStatus.value ? 24 : 12),
          ),
          onPageChanged: (i, m) {
            controller.currentIndex.value = i;
            controller.maxPage.value = m;
          },
        ),
      ),
    );
  }

  Widget buildVertical(ColorScheme colorScheme) {
    final bodyStyle = TextStyle(
      fontFamily: controller.settings.novelReaderFontFamily,
      fontSize: controller.settings.novelReaderFontSize.value.toDouble(),
      height: controller.settings.novelReaderLineSpacing.value,
      color: AppColor
          .novelThemes[controller.settings.novelReaderTheme.value]!.last,
    );
    return SizedBox(
      height: double.infinity,
      child: Padding(
        padding: EdgeInsets.only(
          top: AppStyle.statusBarHeight,
        ),
        child: Padding(
          padding: AppStyle.edgeInsetsA12.copyWith(
            bottom: (controller.settings.novelReaderShowStatus.value ? 32 : 12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Obx(
                () => controller.progress.value > 0.02
                    ? Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          _currentChapterName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _statusTextStyle(),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              Expanded(
                child: EasyRefresh(
                  header: const M3ERefreshHeader(triggerOffset: 80),
                  footer: const M3EReaderFooter(triggerOffset: 80),
                  refreshOnStart: false,
                  onRefresh: () async {
                    controller.forwardChapter();
                  },
                  onLoad: () async {
                    controller.nextChapter();
                  },
                  child: SingleChildScrollView(
                    controller: controller.scrollController,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _currentChapterName,
                          style: bodyStyle.copyWith(
                            fontSize: (bodyStyle.fontSize ?? 16) + 6,
                            fontWeight: FontWeight.w700,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          controller.content.value,
                          textAlign: TextAlign.justify,
                          style: bodyStyle,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildPicture(ColorScheme colorScheme) {
    return Padding(
      padding: EdgeInsets.only(
        top: AppStyle.statusBarHeight,
      ),
      child: EasyRefresh(
        header: const M3ERefreshHeader(triggerOffset: 80),
        footer: const M3EReaderFooter(triggerOffset: 80),
        refreshOnStart: false,
        onRefresh: () async {
          controller.forwardChapter();
        },
        onLoad: () async {
          controller.nextChapter();
        },
        child: controller.direction.value != ReaderDirection.kUpToDown
            ? PageView.builder(
                controller: controller.pageController,
                itemCount: controller.pictures.length,
                reverse:
                    controller.direction.value == ReaderDirection.kRightToLeft,
                onPageChanged: (e) {
                  controller.currentIndex.value = e;
                  controller.maxPage.value = controller.pictures.length;
                },
                itemBuilder: (_, i) {
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: (controller.settings.novelReaderShowStatus.value
                          ? 24
                          : 12),
                    ),
                    child: GestureDetector(
                      onDoubleTap: () {
                        DialogUtils.showImageViewer(
                            i, controller.pictures.toList());
                      },
                      child: controller.isLocal
                          ? LocalImage(
                              controller.pictures[i],
                              fit: BoxFit.contain,
                            )
                          : NetImage(
                              controller.pictures[i],
                              fit: BoxFit.contain,
                              progress: true,
                            ),
                    ),
                  );
                })
            : ListView.separated(
                controller: controller.scrollController,
                itemCount: controller.pictures.length,
                padding: EdgeInsets.zero,
                separatorBuilder: (_, i) => AppStyle.vGap4,
                itemBuilder: (_, i) {
                  return GestureDetector(
                    onDoubleTap: () {
                      DialogUtils.showImageViewer(
                          i, controller.pictures.toList());
                    },
                    child: controller.isLocal
                        ? LocalImage(
                            controller.pictures[i],
                            fit: BoxFit.fitWidth,
                          )
                        : NetImage(
                            controller.pictures[i],
                            fit: BoxFit.fitWidth,
                            progress: true,
                          ),
                  );
                }),
      ),
    );
  }

  Widget buildSilderBar(ColorScheme colorScheme, TextTheme textTheme) {
    if (controller.direction.value == ReaderDirection.kUpToDown) {
      return Obx(
        () {
          var value = controller.progress.value.clamp(0.0, 1.0);
          return SizedBox(
            height: 44,
            child: Row(
              children: [
                SizedBox(
                  width: 42,
                  child: Text(
                    "${(value * 100).round()}%",
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: textTheme.labelMedium?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                AppStyle.hGap8,
                Expanded(
                  child: M3ESlider(
                    min: 0.0,
                    max: 100.0,
                    divisions: 100,
                    value: (value * 100).roundToDouble().clamp(0.0, 100.0),
                    label: "${(value * 100).round()}%",
                    onChanged: (e) {
                      if (controller.scrollController.hasClients) {
                        controller.scrollController.jumpTo(
                          controller.scrollController.position.maxScrollExtent *
                              (e / 100.0),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          );
        },
      );
    }
    return Obx(
      () {
        var total = controller.maxPage.value;
        var current =
            (controller.currentIndex.value + 1).clamp(1, total > 0 ? total : 1);
        if (total <= 1) {
          return SizedBox(
            height: 44,
            child: Center(
              child: Text(
                "$current / ${total > 0 ? total : 1}",
                style: textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          );
        }
        return SizedBox(
          height: 44,
          child: Row(
            children: [
              SizedBox(
                width: 36,
                child: Text(
                  "$current",
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: textTheme.labelMedium?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              AppStyle.hGap8,
              Expanded(
                child: M3ESlider(
                  min: 1.0,
                  max: total.toDouble(),
                  divisions: total - 1,
                  value: current.toDouble().clamp(1.0, total.toDouble()),
                  label: "$current / $total",
                  onChanged: (e) {
                    controller.jumpToPage((e - 1).round().clamp(0, total - 1));
                  },
                ),
              ),
              AppStyle.hGap8,
              SizedBox(
                width: 36,
                child: Text(
                  "$total",
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget buildBottomStatus() {
    return Positioned(
      right: 8,
      left: 8,
      bottom: 4,
      child: Obx(
        () => Offstage(
          offstage: !controller.settings.novelReaderShowStatus.value,
          child: Container(
            padding: AppStyle.edgeInsetsA12.copyWith(top: 4, bottom: 4),
            child: Obx(
              () => Row(
                children: [
                  buildConnectivity(),
                  buildBattery(),
                  if (controller.currentTime.value.isNotEmpty) ...[
                    Icon(
                      Remix.time_line,
                      size: 12,
                      color: color.withValues(alpha: .6),
                    ),
                    AppStyle.hGap4,
                    Text(
                      controller.currentTime.value,
                      style: _statusTextStyle(),
                    ),
                    AppStyle.hGap8,
                  ],
                  const Expanded(child: SizedBox()),
                  controller.direction.value != ReaderDirection.kUpToDown
                      ? Text(
                          "${controller.currentIndex.value + 1} / ${controller.maxPage.value}",
                          style: _statusTextStyle(),
                        )
                      : Text(
                          "${(controller.progress.value * 100).toStringAsFixed(0)}%",
                          style: _statusTextStyle(),
                        ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget buildConnectivity() {
    var connectivityType = controller.connectivityType.value;
    IconData icon = Remix.wifi_line;
    var name = "WiFi";
    switch (connectivityType) {
      case ConnectivityResult.bluetooth:
        icon = Remix.wifi_line;
        name = "蓝牙";
        break;
      case ConnectivityResult.ethernet:
        icon = Remix.computer_line;
        name = "有线";
        break;
      case ConnectivityResult.mobile:
        icon = Remix.base_station_line;
        name = "流量";
        break;
      case ConnectivityResult.wifi:
        icon = Remix.wifi_line;
        name = "WiFi";
        break;
      case ConnectivityResult.vpn:
        icon = Remix.shield_keyhole_line;
        name = "VPN";
        break;
      case ConnectivityResult.none:
        icon = Remix.wifi_off_line;
        name = "无网络";
        break;
      case ConnectivityResult.other:
        icon = Remix.question_line;
        name = "未知";
        break;
      default:
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 12, color: color.withValues(alpha: .6)),
        AppStyle.hGap4,
        Text(
          name,
          style: _statusTextStyle(),
        ),
        AppStyle.hGap8,
      ],
    );
  }

  Widget buildBattery() {
    var battery = controller.batteryLevel.value;
    return Visibility(
      visible: controller.showBattery.value,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            battery <= 20 ? Remix.battery_low_line : Remix.battery_line,
            size: 12,
            color: color.withValues(alpha: .6),
          ),
          AppStyle.hGap4,
          Text(
            "$battery%",
            style: _statusTextStyle(),
          ),
          AppStyle.hGap8,
        ],
      ),
    );
  }
}
