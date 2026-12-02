import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view.dart';
import 'package:remixicon/remixicon.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:zai_m3e/app/app_constant.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/log.dart';
import 'package:zai_m3e/modules/comic/reader/comic_reader_controller.dart';
import 'package:zai_m3e/widgets/custom_header.dart';
import 'package:zai_m3e/widgets/local_image.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/reader_preload_page_view.dart';
import 'package:zai_m3e/widgets/status/app_empty_widget.dart';
import 'package:zai_m3e/widgets/status/app_error_widget.dart';
import 'package:zai_m3e/widgets/status/app_loadding_widget.dart';

class ComicReaderPage extends GetView<ComicReaderController> {
  const ComicReaderPage({super.key});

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
        child: Scaffold(
          backgroundColor: Colors.black,
          resizeToAvoidBottomInset: false,
          body: _readerBody(Stack(
            children: [
              Obx(
                () => Offstage(
                  offstage: controller.detail.value.chapterId == 0,
                  child: RepaintBoundary(
                    child: GestureDetector(
                      onTap: () {
                        controller.setShowControls();
                      },
                      child: controller.direction.value ==
                              ReaderDirection.kUpToDown
                          ? buildVertical(context, colorScheme)
                          : buildHorizontal(colorScheme),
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
                    onRefresh: () => controller.loadDetail(),
                  ),
                ),
              ),
              Positioned(
                right: 10,
                bottom: 8,
                child: Obx(
                  () => Offstage(
                    offstage: !controller.settings.comicReaderShowStatus.value,
                    child: Container(
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHigh
                            .withValues(alpha: 0.78),
                        borderRadius: AppStyle.radiusFull,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      child: Obx(
                        () => Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            buildConnectivity(colorScheme, textTheme),
                            buildBattery(colorScheme, textTheme),
                            if (controller.currentTime.value.isNotEmpty) ...[
                              Icon(
                                Remix.time_line,
                                size: 12,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              AppStyle.hGap4,
                              Text(
                                controller.currentTime.value,
                                style: textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  height: 1.0,
                                ),
                              ),
                              AppStyle.hGap8,
                            ],
                            Container(
                              constraints: const BoxConstraints(maxWidth: 110),
                              child: Text(
                                controller.detail.value.chapterTitle,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSurface,
                                  height: 1.0,
                                ),
                              ),
                            ),
                            AppStyle.hGap8,
                            Text(
                              "${controller.currentIndex.value + 1} / ${controller.detail.value.pageUrls.length}",
                              style: textTheme.labelSmall?.copyWith(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w700,
                                height: 1.0,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              //顶部控制栏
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
                          child: Obx(
                            () => Text(
                              controller.chapters[controller.chapterIndex.value]
                                  .chapterTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: colorScheme.onSurface,
                              ),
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
                                    tooltip: "上一话",
                                    color: colorScheme.primary,
                                    onPressed: controller.forwardChapter,
                                    icon: const Icon(Remix.skip_back_line),
                                  ),
                                  Obx(
                                    () => Visibility(
                                      visible: controller.settings
                                          .comicReaderShowViewPoint.value,
                                      child: M3EButton.icon(
                                        style: M3EButtonStyle.text,
                                        size: M3EButtonSize.xs,
                                        onPressed: controller.showComment,
                                        icon: Badge(
                                          label: Text(
                                            "${controller.viewPoints.length}",
                                          ),
                                          child: const Icon(
                                            Remix.chat_smile_2_line,
                                            size: 18,
                                          ),
                                        ),
                                        label: const Text("吐槽"),
                                      ),
                                    ),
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
                                    tooltip: "下一话",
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
      childBuilder: (context, physics) => PhotoViewGestureDetectorScope(
        axis: Axis.horizontal,
        child: ReaderPreloadPageView(
          controller: controller.preloadPageController,
          onPageChanged: (e) {
            controller.currentIndex.value = e;
          },
          reverse: controller.direction.value == ReaderDirection.kRightToLeft,
          physics: controller.lockSwipe.value
              ? const NeverScrollableScrollPhysics()
              : physics,
          itemCount: controller.detail.value.pageUrls.length,
          preloadPagesCount: controller.settings.eInkMode.value ? 2 : 4,
          itemBuilder: (_, i) {
            var url = controller.detail.value.pageUrls[i];
            if (i == controller.detail.value.pageUrls.length - 1 &&
                url == "TC") {
              return buildViewPoints();
            }
            return PhotoView.customChild(
              wantKeepAlive: true,
              initialScale: 1.0,
              onScaleEnd: (context, detail, e) {
                controller.lockSwipe.value = (e.scale ?? 1) > 1.0;
              },
              child: controller.detail.value.isLocal
                  ? LocalImage(url, fit: BoxFit.contain)
                  : NetImage(
                      url,
                      fit: BoxFit.contain,
                      progress: true,
                    ),
            );
          },
        ),
      ),
    );
  }

  Widget buildVertical(BuildContext context, ColorScheme colorScheme) {
    final viewportHeight = MediaQuery.sizeOf(context).height;
    return EasyRefresh(
      header: const M3ERefreshHeader(triggerOffset: 80),
      footer: const M3EReaderFooter(triggerOffset: 80),
      refreshOnStart: false,
      onRefresh: () async {
        controller.forwardChapter();
      },
      onLoad: () async {
        controller.nextChapter();
      },
      child: ScrollablePositionedList.builder(
        itemScrollController: controller.itemScrollController,
        itemCount: controller.detail.value.pageUrls.length,
        itemPositionsListener: controller.itemPositionsListener,
        itemBuilder: (_, i) {
          if (i == controller.detail.value.pageUrls.length - 1 &&
              controller.detail.value.pageUrls[i] == "TC") {
            return ConstrainedBox(
              constraints: BoxConstraints(minHeight: viewportHeight),
              child: buildViewPoints(shrinkWrap: true),
            );
          }
          var url = controller.detail.value.pageUrls[i];
          return Container(
            constraints: const BoxConstraints(
              minHeight: 200,
            ),
            child: controller.detail.value.isLocal
                ? LocalImage(url, fit: BoxFit.contain)
                : NetImage(
                    url,
                    fit: BoxFit.fitWidth,
                    progress: true,
                  ),
          );
        },
      ),
    );
  }

  Widget buildSilderBar(ColorScheme colorScheme, TextTheme textTheme) {
    return Obx(
      () {
        var total = controller.detail.value.pageUrls.length;
        var current = (controller.currentIndex.value + 1).clamp(1, total > 0 ? total : 1);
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

  Widget buildViewPoints({bool shrinkWrap = false}) {
    final darkTheme = AppStyle.m3eDarkTheme;
    final colorScheme = darkTheme.colorScheme;
    final textTheme = darkTheme.textTheme;
    return Obx(
      () => ListView(
        shrinkWrap: shrinkWrap,
        physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
        padding: EdgeInsets.fromLTRB(
          16,
          shrinkWrap ? 20 : AppStyle.statusBarHeight + 24,
          16,
          24 + AppStyle.bottomBarHeight,
        ),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLow,
              borderRadius: AppStyle.radius24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  "吐槽 (${controller.viewPoints.length})",
                  style: textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                AppStyle.vGap12,
                if (controller.viewPoints.isEmpty)
                  const M3EEmptyViewPointsWidget()
                else ...[
                  SelectionArea(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: controller.viewPoints
                          .take(10)
                          .map(
                            (e) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerHigh,
                                borderRadius: AppStyle.radiusFull,
                              ),
                              child: Text(
                                e.content,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: M3EButton(
                      style: M3EButtonStyle.tonal,
                      size: M3EButtonSize.sm,
                      onPressed: controller.showComment,
                      child: const Text("查看更多"),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildConnectivity(ColorScheme colorScheme, TextTheme textTheme) {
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
        break;
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(
          icon,
          size: 12,
          color: colorScheme.onSurfaceVariant,
        ),
        AppStyle.hGap4,
        Text(
          name,
          style: textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
            height: 1.0,
          ),
        ),
        AppStyle.hGap8,
      ],
    );
  }

  Widget buildBattery(ColorScheme colorScheme, TextTheme textTheme) {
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
            color: colorScheme.onSurfaceVariant,
          ),
          AppStyle.hGap4,
          Text(
            "$battery%",
            style: textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.0,
            ),
          ),
          AppStyle.hGap8,
        ],
      ),
    );
  }
}
