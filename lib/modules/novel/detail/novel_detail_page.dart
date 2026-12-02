import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/utils.dart';
import 'package:zai_m3e/modules/novel/detail/novel_detail_controller.dart';
import 'package:zai_m3e/services/app_settings_service.dart';
import 'package:zai_m3e/widgets/expandable_selectable_text.dart';
import 'package:zai_m3e/widgets/m3e_menu_utils.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/shadow_card.dart';
import 'package:zai_m3e/widgets/status/app_error_widget.dart';
import 'package:zai_m3e/widgets/status/app_loadding_widget.dart';

class NovelDetailPage extends StatelessWidget {
  final int id;
  final NovelDetailControler controller;
  NovelDetailPage(this.id, {super.key})
      : controller = Get.put(
          NovelDetailControler(id),
          tag: DateTime.now().millisecondsSinceEpoch.toString(),
        );

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Obx(
          () => Text(
            controller.detail.value.name.isEmpty
                ? "小说详情"
                : controller.detail.value.name,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: M3EPopupMenuButton<String>(
              tooltip: "更多",
              triggerStyle: M3EButtonStyle.text,
              icon: const Icon(Icons.more_vert_rounded),
              style: compactMenuStyle(
                context,
                const ['下载', '分享'],
                hasLeadingIcon: true,
              ),
              onSelected: (v) {
                if (v == 'download') {
                  controller.download();
                } else if (v == 'share') {
                  controller.share();
                }
              },
              itemBuilder: (_) => [
                M3EPopupMenuItem<String>(
                  value: 'download',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Remix.download_line,
                        size: 18,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      AppStyle.hGap12,
                      const Text("下载"),
                    ],
                  ),
                ),
                M3EPopupMenuItem<String>(
                  value: 'share',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Remix.share_box_line,
                        size: 18,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      AppStyle.hGap12,
                      const Text("分享"),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Obx(
            () => Offstage(
              offstage: controller.detail.value.novelId == 0,
              child: M3EPullToRefreshIndicator(
                onRefresh: () async {
                  controller.refreshDetail();
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    12,
                    8,
                    12,
                    108 + AppStyle.bottomBarHeight,
                  ),
                  children: [
                    _buildHeader(context),
                    Obx(
                      () => Offstage(
                        offstage: controller.history.value == null,
                        child: Padding(
                          padding: AppStyle.edgeInsetsT12,
                          child: ShadowCard(
                            radius: 16,
                            color: colorScheme.primaryContainer,
                            onTap: controller.read,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Remix.play_circle_fill,
                                    color: colorScheme.onPrimaryContainer,
                                    size: 22,
                                  ),
                                  AppStyle.hGap12,
                                  Expanded(
                                    child: Text(
                                      "上次看到：${controller.history.value?.volumeName ?? ""} ${controller.history.value?.chapterName ?? ""}",
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.titleSmall?.copyWith(
                                        color: colorScheme.onPrimaryContainer,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right,
                                    color: colorScheme.onPrimaryContainer,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    AppStyle.vGap12,
                    _buildChapter(context),
                  ],
                ),
              ),
            ),
          ),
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
                onRefresh: () => controller.loadDetail(),
              ),
            ),
          ),
          Obx(
            () => Offstage(
              offstage: controller.detail.value.novelId == 0,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    16 + AppStyle.bottomBarHeight,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        M3EHorizontalFloatingToolbar(
                          expanded: true,
                          content: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Obx(
                                () => M3EButton.icon(
                                  style: M3EButtonStyle.text,
                                  size: M3EButtonSize.sm,
                                  onPressed: controller.subscribe,
                                  icon: Icon(
                                    controller.subscribeStatus.value
                                        ? Remix.heart_fill
                                        : Remix.heart_line,
                                    size: 18,
                                    color: controller.subscribeStatus.value
                                        ? colorScheme.primary
                                        : null,
                                  ),
                                  label: Text(
                                    controller.subscribeStatus.value
                                        ? "已订阅"
                                        : "订阅",
                                  ),
                                ),
                              ),
                              M3EButton.icon(
                                style: M3EButtonStyle.text,
                                size: M3EButtonSize.sm,
                                onPressed: controller.comment,
                                icon: const Icon(Remix.chat_2_line, size: 18),
                                label: const Text("评论"),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        M3EExtendedFab(
                          onPressed: controller.read,
                          size: M3EFabSize.medium,
                          color: M3EFabColor.primary,
                          icon: const Icon(Remix.book_read_line, size: 24),
                          label: "开始阅读",
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return ShadowCard(
      radius: 24,
      color: colorScheme.surfaceContainerLow,
      child: Padding(
        padding: AppStyle.edgeInsetsA12,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                NetImage(
                  controller.detail.value.cover,
                  width: 118,
                  height: 158,
                  borderRadius: 16,
                ),
                AppStyle.hGap12,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      Text(
                        controller.detail.value.name,
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      AppStyle.vGap8,
                      _buildInfoItems(
                        context,
                        iconData: Remix.user_smile_line,
                        children: controller.detail.value.authors
                            .split("/")
                            .map(
                              (e) => InkWell(
                                borderRadius: AppStyle.radiusFull,
                                onTap: () => controller.toAuthorDetail(e),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colorScheme.secondaryContainer,
                                    borderRadius: AppStyle.radiusFull,
                                  ),
                                  child: Text(
                                    e,
                                    style: textTheme.labelMedium?.copyWith(
                                      color: colorScheme.onSecondaryContainer,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      _buildInfo(
                        context,
                        title: controller.detail.value.types
                            .map((e) => e)
                            .join("/"),
                        iconData: Remix.hashtag,
                      ),
                      _buildInfo(
                        context,
                        title:
                            "${Utils.formatTimestampToDate(controller.detail.value.lastUpdateTime)} ${controller.detail.value.status}",
                        iconData: Icons.schedule,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            AppStyle.vGap12,
            Obx(
              () {
                final expanded = controller.expandDescription.value;
                final animDuration = AppSettingsService.instance.eInkMode.value
                    ? Duration.zero
                    : const Duration(milliseconds: 240);
                return Material(
                  color: colorScheme.surfaceContainer,
                  borderRadius: AppStyle.radius12,
                  clipBehavior: Clip.antiAlias,
                  child: ExpandableSelectableText(
                    text: controller.detail.value.introduction,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 3,
                    expanded: expanded,
                    duration: animDuration,
                    padding: AppStyle.edgeInsetsA12,
                    borderRadius: AppStyle.radius12,
                    onToggle: () {
                      controller.expandDescription.value = !expanded;
                    },
                    hintBuilder: (context, isExpanded) => Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppStyle.vGap4,
                        Align(
                          alignment: Alignment.centerRight,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isExpanded ? "收起" : "展开",
                                style: textTheme.labelMedium?.copyWith(
                                  color: colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              AppStyle.hGap4,
                              AnimatedRotation(
                                turns: isExpanded ? 0.5 : 0.0,
                                duration: animDuration,
                                curve: Curves.easeOutCubic,
                                child: Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 18,
                                  color: colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChapter(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Obx(
      () => Column(
        children: controller.detail.value.volume
            .map(
              (item) => Padding(
                padding: AppStyle.edgeInsetsB8,
                child: ShadowCard(
                  radius: 16,
                  color: colorScheme.surfaceContainerLow,
                  child: ExpansionTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: AppStyle.radius16,
                    ),
                    collapsedShape: RoundedRectangleBorder(
                      borderRadius: AppStyle.radius16,
                    ),
                    title: Text(
                      "${item.volumeName} (共${item.chapters.length}章)",
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    tilePadding: AppStyle.edgeInsetsH16,
                    childrenPadding:
                        const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    children: [
                      M3ESegmentedColumn(
                        outerRadius: 16,
                        innerRadius: 4,
                        gap: 3,
                        padding: EdgeInsets.zero,
                        color: colorScheme.surfaceContainer,
                        onTap: (i) {
                          controller.readChapter(item, item.chapters[i]);
                        },
                        children: item.chapters.map((chapter) {
                          final current =
                              controller.history.value?.chapterId ==
                                  chapter.chapterId;
                          return M3EListItem(
                            minHeight: 48,
                            headline: Text(
                              chapter.chapterName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyMedium?.copyWith(
                                color: current
                                    ? colorScheme.primary
                                    : colorScheme.onSurface,
                                fontWeight: current
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                            trailing: current
                                ? Icon(
                                    Remix.play_circle_fill,
                                    size: 18,
                                    color: colorScheme.primary,
                                  )
                                : Icon(
                                    Icons.chevron_right,
                                    size: 18,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildInfo(
    BuildContext context, {
    required String title,
    IconData iconData = Icons.tag,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            iconData,
            color: colorScheme.onSurfaceVariant,
            size: 16,
          ),
          AppStyle.hGap8,
          Expanded(
            child: Text(
              title,
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItems(
    BuildContext context, {
    required List<Widget> children,
    IconData iconData = Icons.tag,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            iconData,
            color: colorScheme.onSurfaceVariant,
            size: 16,
          ),
          AppStyle.hGap8,
          Expanded(
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}
