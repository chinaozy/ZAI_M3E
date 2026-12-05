import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/utils.dart';
import 'package:zai_m3e/models/novel/novel_detail_model.dart';
import 'package:zai_m3e/modules/common/download/novel/novel_downloaded_detail_controller.dart';
import 'package:zai_m3e/services/app_settings_service.dart';
import 'package:zai_m3e/services/novel_download_service.dart';
import 'package:zai_m3e/widgets/expandable_selectable_text.dart';
import 'package:zai_m3e/widgets/m3e_menu_utils.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/shadow_card.dart';

class NovelDownloadedDetailPage extends StatelessWidget {
  final NovelDownloadedItem info;
  final NovelDownloadedDetailController controller;
  NovelDownloadedDetailPage(this.info, {super.key})
      : controller = Get.put(
          NovelDownloadedDetailController(info),
          tag: DateTime.now().millisecondsSinceEpoch.toString(),
        );

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(info.novelName),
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
              Obx(
                () => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < controller.volumes.length; i++)
                      _buildVolume(
                        context,
                        controller.volumes[i],
                        initiallyExpanded: i == 0,
                      ),
                  ],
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
    final typesText = meta?.types.join("/") ?? "";
    final statusText = meta?.status ?? "";
    final lastUpdate = meta?.lastUpdateTime ?? 0;
    final introduction = meta?.introduction ?? "";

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
                  info.novelCover,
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
                        info.novelName,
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
                      if (typesText.isNotEmpty)
                        _buildInfo(
                          context,
                          title: typesText,
                          iconData: Remix.hashtag,
                        ),
                      if (scheduleParts.isNotEmpty)
                        _buildInfo(
                          context,
                          title: scheduleParts.join(" "),
                          iconData: Icons.schedule,
                        ),
                      Obx(
                        () => _buildInfo(
                          context,
                          title:
                              "已下载 ${controller.totalChapterCount} 章 · 离线阅读",
                          iconData: Remix.download_2_line,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (introduction.isNotEmpty) ...[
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
                    text: introduction,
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

  Widget _buildVolume(
    BuildContext context,
    NovelDetailVolume item, {
    required bool initiallyExpanded,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      key: ValueKey(item.volumeId),
      padding: const EdgeInsets.only(bottom: 10),
      child: ShadowCard(
        radius: 20,
        color: colorScheme.surfaceContainerLow,
        child: Theme(
          data: Theme.of(context).copyWith(
            dividerColor: Colors.transparent,
          ),
          child: ExpansionTile(
            initiallyExpanded: initiallyExpanded,
            shape: RoundedRectangleBorder(
              borderRadius: AppStyle.radius16,
            ),
            collapsedShape: RoundedRectangleBorder(
              borderRadius: AppStyle.radius16,
            ),
            title: Row(
              children: [
                Obx(() {
                  if (!controller.editMode.value) {
                    return const SizedBox.shrink();
                  }
                  final allSelected = controller.isVolumeAllSelected(item);
                  final partialSelected =
                      controller.isVolumePartiallySelected(item);
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: SizedBox(
                      width: 32,
                      height: 32,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        tooltip: allSelected ? "取消全选本卷" : "全选本卷",
                        onPressed: () => controller.toggleVolume(item),
                        icon: Icon(
                          allSelected
                              ? Icons.check_circle_rounded
                              : partialSelected
                                  ? Icons.remove_circle_outline_rounded
                                  : Icons.radio_button_unchecked_rounded,
                          size: 20,
                          color: (allSelected || partialSelected)
                              ? colorScheme.primary
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  );
                }),
                Expanded(
                  child: Text(
                    "${item.volumeName} (共${item.chapters.length}章)",
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            tilePadding: AppStyle.edgeInsetsH16,
            childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            children: [
              Obx(() {
                final editing = controller.editMode.value;
                return M3ESegmentedColumn(
                  outerRadius: 16,
                  innerRadius: 4,
                  gap: 3,
                  padding: EdgeInsets.zero,
                  color: colorScheme.surfaceContainer,
                  onTap: (i) {
                    final chapter = item.chapters[i];
                    if (editing) {
                      controller.selectItem(chapter);
                    } else {
                      controller.readChapter(item, chapter);
                    }
                  },
                  onLongPress: editing
                      ? null
                      : (i) =>
                          controller.enterEditModeWithChapter(item.chapters[i]),
                  children: item.chapters.map((chapter) {
                    final current = controller.history.value?.chapterId ==
                        chapter.chapterId;
                    final selected = controller.selectItems.contains(chapter);
                    return M3EListItem(
                      minHeight: 48,
                      headline: Text(
                        chapter.chapterName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          color: (editing ? selected : current)
                              ? colorScheme.primary
                              : colorScheme.onSurface,
                          fontWeight: (editing ? selected : current)
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                      trailing: editing
                          ? Icon(
                              selected
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 20,
                              color: selected
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant,
                            )
                          : current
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
                );
              }),
            ],
          ),
        ),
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
