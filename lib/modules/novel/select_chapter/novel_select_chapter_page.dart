import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/models/novel/novel_detail_model.dart';
import 'package:zai_m3e/modules/novel/select_chapter/novel_select_chapter_controller.dart';
import 'package:zai_m3e/services/novel_download_service.dart';
import 'package:zai_m3e/widgets/shadow_card.dart';
import 'package:zai_m3e/widgets/status/app_error_widget.dart';
import 'package:zai_m3e/widgets/status/app_loadding_widget.dart';

class NovelSelectChapterPage extends StatelessWidget {
  final int novelId;
  final NovelSelectChapterController controller;
  NovelSelectChapterPage(this.novelId, {super.key})
      : controller = Get.put(
          NovelSelectChapterController(novelId),
          tag: DateTime.now().millisecondsSinceEpoch.toString(),
        );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("选择下载章节"),
        actions: [
          M3EButton(
            style: M3EButtonStyle.text,
            onPressed: controller.toDownloadManage,
            child: const Text("下载管理"),
          ),
        ],
      ),
      body: Stack(
        children: [
          M3EPullToRefreshIndicator(
            onRefresh: () async {
              controller.loadDetail();
            },
            child: _buildVolumes(context),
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
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: M3EHorizontalFloatingToolbar(
        expanded: true,
        content: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            M3EButton.icon(
              onPressed: controller.selectAll,
              style: M3EButtonStyle.tonal,
              icon: const Icon(Remix.checkbox_line, size: 18),
              label: const Text("全选"),
            ),
            AppStyle.hGap8,
            M3EButton.icon(
              onPressed: controller.cleanAll,
              style: M3EButtonStyle.tonal,
              icon: const Icon(Remix.checkbox_blank_line, size: 18),
              label: const Text("清空"),
            ),
            AppStyle.hGap8,
            M3EButton.icon(
              onPressed: controller.startDownload,
              style: M3EButtonStyle.filled,
              icon: const Icon(Remix.download_line, size: 18),
              label: const Text("下载选中"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVolumes(BuildContext context) {
    return Obx(
      () => ListView.builder(
        padding: EdgeInsets.fromLTRB(12, 8, 12, 96 + AppStyle.bottomBarHeight),
        itemCount: controller.volumes.length,
        itemBuilder: (_, i) {
          var item = controller.volumes[i];
          return _buildChapters(
            context,
            item,
            initiallyExpanded: i == 0,
          );
        },
      ),
    );
  }

  Widget _buildChapters(
    BuildContext context,
    NovelDetailVolume item, {
    required bool initiallyExpanded,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final selectedSet = controller.selectIds[item.volumeId]!;

    return Padding(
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
            tilePadding: AppStyle.edgeInsetsH16,
            childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            title: Row(
              children: [
                Obx(() {
                  final downloadIds = NovelDownloadService.instance.downloadIds;
                  final selectableChapters = item.chapters
                      .where((c) => !downloadIds
                          .contains("${novelId}_${c.volumeId}_${c.chapterId}"))
                      .toList();
                  final allSelected = selectableChapters.isNotEmpty &&
                      selectableChapters
                          .every((c) => selectedSet.contains(c.chapterId));
                  final partialSelected = !allSelected &&
                      selectableChapters
                          .any((c) => selectedSet.contains(c.chapterId));
                  final canSelect = selectableChapters.isNotEmpty;

                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: SizedBox(
                      width: 32,
                      height: 32,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        tooltip: !canSelect
                            ? "本卷已全部下载"
                            : allSelected
                                ? "取消全选本卷"
                                : "全选本卷",
                        onPressed: !canSelect
                            ? null
                            : () {
                                if (allSelected) {
                                  selectedSet.removeAll(
                                    selectableChapters.map((e) => e.chapterId),
                                  );
                                } else {
                                  selectedSet.addAll(
                                    selectableChapters.map((e) => e.chapterId),
                                  );
                                }
                              },
                        icon: Icon(
                          !canSelect || allSelected
                              ? Icons.check_circle_rounded
                              : partialSelected
                                  ? Icons.remove_circle_outline_rounded
                                  : Icons.radio_button_unchecked_rounded,
                          size: 20,
                          color: !canSelect
                              ? colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.45)
                              : (allSelected || partialSelected)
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
            children: [
              Obx(() {
                final downloadIds = NovelDownloadService.instance.downloadIds;
                return M3ESegmentedColumn(
                  outerRadius: 16,
                  innerRadius: 4,
                  gap: 3,
                  padding: EdgeInsets.zero,
                  color: colorScheme.surfaceContainer,
                  onTap: (i) {
                    final chapter = item.chapters[i];
                    final taskId =
                        "${novelId}_${chapter.volumeId}_${chapter.chapterId}";
                    if (downloadIds.contains(taskId)) {
                      return;
                    }
                    controller.selectItem(chapter);
                  },
                  children: item.chapters.map((chapter) {
                    final taskId =
                        "${novelId}_${chapter.volumeId}_${chapter.chapterId}";
                    final isDownloaded = downloadIds.contains(taskId);
                    final isSelected = selectedSet.contains(chapter.chapterId);
                    return M3EListItem(
                      minHeight: 48,
                      headline: Text(
                        chapter.chapterName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          color: isDownloaded
                              ? colorScheme.onSurface.withValues(alpha: 0.45)
                              : isSelected
                                  ? colorScheme.primary
                                  : colorScheme.onSurface,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      trailing: isDownloaded
                          ? Text(
                              "已下载",
                              style: textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant
                                    .withValues(alpha: 0.7),
                              ),
                            )
                          : Icon(
                              isSelected
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 20,
                              color: isSelected
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant,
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
}
