import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/utils.dart';
import 'package:zai_m3e/models/comic/detail_info.dart';
import 'package:zai_m3e/modules/common/download/comic/comic_downloaded_detail_controller.dart';
import 'package:zai_m3e/services/app_settings_service.dart';
import 'package:zai_m3e/services/comic_download_service.dart';
import 'package:zai_m3e/widgets/expandable_selectable_text.dart';
import 'package:zai_m3e/widgets/m3e_menu_utils.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/shadow_card.dart';

class ComicDownloadedDetailPage extends StatelessWidget {
  final ComicDownloadedItem info;
  final ComicDownloadedDetailController controller;
  ComicDownloadedDetailPage(this.info, {super.key})
      : controller = Get.put(
          ComicDownloadedDetailController(info),
          tag: DateTime.now().millisecondsSinceEpoch.toString(),
        );

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(info.comicName),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Obx(() {
              final editing = controller.editMode.value;
              final labels = [
                '在线详情',
                '追加下载',
                editing ? '退出管理' : '管理章节',
              ];
              return M3EPopupMenuButton<String>(
                tooltip: "更多",
                triggerStyle: M3EButtonStyle.text,
                icon: const Icon(Icons.more_vert_rounded),
                style: compactMenuStyle(context, labels, hasLeadingIcon: true),
                onSelected: (v) {
                  if (v == 'detail') {
                    controller.toDetail();
                  } else if (v == 'append') {
                    controller.toAddDownload();
                  } else if (v == 'manage') {
                    editing
                        ? controller.exitEditMode()
                        : controller.setEditMode();
                  }
                },
                itemBuilder: (_) => [
                  M3EPopupMenuItem<String>(
                    value: 'detail',
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Remix.information_line,
                          size: 18,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        AppStyle.hGap12,
                        const Text("在线详情"),
                      ],
                    ),
                  ),
                  M3EPopupMenuItem<String>(
                    value: 'append',
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Remix.add_line,
                          size: 18,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        AppStyle.hGap12,
                        const Text("追加下载"),
                      ],
                    ),
                  ),
                  M3EPopupMenuItem<String>(
                    value: 'manage',
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          editing
                              ? Remix.close_line
                              : Remix.checkbox_multiple_line,
                          size: 18,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        AppStyle.hGap12,
                        Text(editing ? "退出管理" : "管理章节"),
                      ],
                    ),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
      body: Stack(
        children: [
          ListView(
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
                                "上次看到：${controller.history.value?.chapterName ?? ""}  第${controller.history.value?.page}页",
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
              Obx(
                () => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: controller.volumes
                      .map((item) => _buildChapters(context, item))
                      .toList(),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                0,
                16,
                16 + AppStyle.bottomBarHeight,
              ),
              child: Obx(
                () => FittedBox(
                  fit: BoxFit.scaleDown,
                  child: !controller.editMode.value
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            M3EHorizontalFloatingToolbar(
                              expanded: true,
                              content: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  M3EButton.icon(
                                    style: M3EButtonStyle.text,
                                    size: M3EButtonSize.sm,
                                    onPressed: controller.toAddDownload,
                                    icon: const Icon(Remix.add_line, size: 18),
                                    label: const Text("追加"),
                                  ),
                                  M3EButton.icon(
                                    style: M3EButtonStyle.text,
                                    size: M3EButtonSize.sm,
                                    onPressed: controller.toDetail,
                                    icon: const Icon(
                                      Remix.information_line,
                                      size: 18,
                                    ),
                                    label: const Text("详情"),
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
                        )
                      : M3EHorizontalFloatingToolbar(
                          expanded: true,
                          content: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              M3EButton.icon(
                                style: M3EButtonStyle.text,
                                size: M3EButtonSize.sm,
                                onPressed: controller.selectAll,
                                icon:
                                    const Icon(Remix.checkbox_line, size: 18),
                                label: Text(
                                  controller.isAllSelected ? "全不选" : "全选",
                                ),
                              ),
                              M3EButton.icon(
                                style: M3EButtonStyle.text,
                                size: M3EButtonSize.sm,
                                onPressed: controller.delete,
                                icon: Icon(
                                  Remix.delete_bin_line,
                                  size: 18,
                                  color: colorScheme.error,
                                ),
                                label: Text(
                                  "删除(${controller.selectItems.length})",
                                  style: TextStyle(color: colorScheme.error),
                                ),
                              ),
                              IconButton(
                                tooltip: "取消",
                                onPressed: controller.exitEditMode,
                                icon: const Icon(Remix.close_line, size: 20),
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
    final meta = info.metadata;
    final authors = meta?.authors ?? const <String>[];
    final types = meta?.types ?? const <String>[];
    final statusText = meta?.status.join("/") ?? "";
    final lastUpdate = meta?.lastUpdateTime ?? 0;
    final description = meta?.description ?? "";

    final scheduleParts = <String>[
      if (lastUpdate > 0) Utils.formatTimestampToDate(lastUpdate),
      if (statusText.isNotEmpty) statusText,
    ];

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
              children: [
                NetImage(
                  info.comicCover,
                  width: 118,
                  height: 158,
                  borderRadius: 16,
                ),
                AppStyle.hGap12,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        info.comicName,
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      AppStyle.vGap8,
                      if (authors.isNotEmpty)
                        _buildInfoItems(
                          context,
                          iconData: Remix.user_smile_line,
                          children: authors
                              .map(
                                (name) => Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colorScheme.secondaryContainer,
                                    borderRadius: AppStyle.radiusFull,
                                  ),
                                  child: Text(
                                    name,
                                    style: textTheme.labelMedium?.copyWith(
                                      color: colorScheme.onSecondaryContainer,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      if (types.isNotEmpty)
                        _buildInfoItems(
                          context,
                          iconData: Remix.hashtag,
                          children: types
                              .map(
                                (tag) => Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colorScheme.surfaceContainerHighest,
                                    borderRadius: AppStyle.radiusFull,
                                  ),
                                  child: Text(
                                    tag,
                                    style: textTheme.labelMedium?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      if (scheduleParts.isNotEmpty)
                        _buildInfo(
                          context,
                          title: scheduleParts.join("  "),
                          iconData: Icons.schedule,
                        ),
                      Obx(
                        () => _buildInfo(
                          context,
                          title:
                              "已下载 ${controller.totalChapterCount} 话 · 离线阅读",
                          iconData: Remix.download_2_line,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (description.isNotEmpty) ...[
              AppStyle.vGap12,
              Obx(() {
                final expanded = controller.expandDescription.value;
                final animDuration = AppSettingsService.instance.eInkMode.value
                    ? Duration.zero
                    : const Duration(milliseconds: 240);
                return Material(
                  color: colorScheme.surfaceContainer,
                  borderRadius: AppStyle.radius12,
                  clipBehavior: Clip.antiAlias,
                  child: ExpandableSelectableText(
                    text: description,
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
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildChapters(BuildContext context, ComicDetailVolume item) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Obx(
      () => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    "${item.title} (共${item.chapters.length}话)",
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                M3EToggleButtonGroup(
                  type: M3EButtonGroupType.connected,
                  size: M3EButtonSize.xs,
                  selectedIndex: item.sortType.value == 1 ? 0 : 1,
                  onSelectedIndexChanged: (idx) {
                    if (idx == null) return;
                    item.sortType.value = idx == 0 ? 1 : 0;
                    item.sort();
                  },
                  actions: const [
                    M3EToggleButtonGroupAction(
                      icon: Icon(Remix.sort_asc, size: 15),
                      label: Text("升序"),
                    ),
                    M3EToggleButtonGroupAction(
                      icon: Icon(Remix.sort_desc, size: 15),
                      label: Text("倒序"),
                    ),
                  ],
                ),
              ],
            ),
          ),
          LayoutBuilder(
            builder: (ctx, constraints) {
              var count = constraints.maxWidth ~/ 160;
              if (count < 3) count = 3;

              return Obx(
                () => MasonryGridView.count(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: (item.showMoreButton && !item.showAll.value)
                      ? 15
                      : item.chapters.length,
                  itemBuilder: (_, i) {
                    if (item.showMoreButton && !item.showAll.value && i == 14) {
                      return Tooltip(
                        message: "展开全部章节",
                        child: M3EButton.icon(
                          style: M3EButtonStyle.tonal,
                          size: M3EButtonSize.sm,
                          shape: M3EButtonShape.square,
                          onPressed: () {
                            item.showAll.value = true;
                          },
                          icon: const Icon(Icons.expand_more),
                          label: const Text("全部"),
                        ),
                      );
                    }
                    final chapter = item.chapters[i];
                    return Tooltip(
                      message: chapter.chapterTitle,
                      child: Obx(() {
                        final editing = controller.editMode.value;
                        final highlighted = editing
                            ? controller.selectItems.contains(chapter)
                            : chapter.chapterId ==
                                controller.history.value?.chapterId;
                        return Material(
                          color: highlighted
                              ? colorScheme.primaryContainer
                              : colorScheme.surfaceContainer,
                          borderRadius: AppStyle.radius12,
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            borderRadius: AppStyle.radius12,
                            onTap: () {
                              if (editing) {
                                controller.selectItem(chapter);
                              } else {
                                controller.readChapter(item, chapter);
                              }
                            },
                            onLongPress: editing
                                ? null
                                : () =>
                                    controller.enterEditModeWithChapter(chapter),
                            child: Container(
                              height: 42,
                              alignment: Alignment.center,
                              padding: AppStyle.edgeInsetsH8,
                              child: Text(
                                chapter.chapterTitle,
                                maxLines: 1,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.labelLarge?.copyWith(
                                  color: highlighted
                                      ? colorScheme.onPrimaryContainer
                                      : colorScheme.onSurface,
                                  fontWeight: highlighted
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    );
                  },
                  crossAxisCount: count,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
              );
            },
          ),
          AppStyle.vGap12,
        ],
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
