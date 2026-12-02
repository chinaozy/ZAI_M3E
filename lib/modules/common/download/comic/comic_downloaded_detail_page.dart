import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/models/comic/detail_info.dart';
import 'package:zai_m3e/modules/common/download/comic/comic_downloaded_detail_controller.dart';

import 'package:zai_m3e/services/comic_download_service.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:get/get.dart';
import 'package:remixicon/remixicon.dart';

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
    return Scaffold(
      appBar: AppBar(
        title: Text(info.comicName),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
        itemCount: info.volumes.length,
        itemBuilder: (_, i) {
          var item = info.volumes[i];
          return _buildChapters(context, item);
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Obx(
        () => M3EHorizontalFloatingToolbar(
          expanded: true,
          content: !controller.editMode.value
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    M3EButton.icon(
                      style: M3EButtonStyle.tonal,
                      onPressed: controller.setEditMode,
                      icon: const Icon(Remix.checkbox_line, size: 18),
                      label: const Text("选择"),
                    ),
                    AppStyle.hGap8,
                    M3EButton.icon(
                      style: M3EButtonStyle.tonal,
                      onPressed: controller.toDetail,
                      icon: const Icon(Remix.information_line, size: 18),
                      label: const Text("详情"),
                    ),
                    AppStyle.hGap8,
                    M3EButton.icon(
                      style: M3EButtonStyle.tonal,
                      onPressed: controller.toAddDownload,
                      icon: const Icon(Remix.add_line, size: 18),
                      label: const Text("追加"),
                    ),
                    AppStyle.hGap8,
                    M3EButton.icon(
                      style: M3EButtonStyle.filled,
                      onPressed: controller.read,
                      icon: const Icon(Remix.play_line, size: 18),
                      label: const Text("阅读"),
                    ),
                  ],
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    M3EButton.icon(
                      style: M3EButtonStyle.tonal,
                      onPressed: controller.selectAll,
                      icon: const Icon(Remix.checkbox_line, size: 18),
                      label: const Text("全选"),
                    ),
                    AppStyle.hGap8,
                    M3EButton.icon(
                      style: M3EButtonStyle.filled,
                      onPressed: controller.delete,
                      icon: const Icon(Remix.delete_bin_line, size: 18),
                      label: const Text("删除"),
                    ),
                    AppStyle.hGap8,
                    M3EButton.icon(
                      style: M3EButtonStyle.outlined,
                      onPressed: controller.exitEditMode,
                      icon: const Icon(Remix.close_line, size: 18),
                      label: const Text("取消"),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildChapters(BuildContext context, ComicDetailVolume item) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Obx(
      () => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: AppStyle.edgeInsetsV8,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    "${item.title}(共${item.chapters.length}话)",
                    style: tt.titleSmall,
                  ),
                ),
                item.sortType.value == 1
                    ? M3EButton.icon(
                        style: M3EButtonStyle.text,
                        size: M3EButtonSize.xs,
                        onPressed: () {
                          item.sortType.value = 0;
                          item.sort();
                        },
                        icon: const Icon(Remix.sort_asc, size: 18),
                        label: const Text("升序"),
                      )
                    : M3EButton.icon(
                        style: M3EButtonStyle.text,
                        size: M3EButtonSize.xs,
                        onPressed: () {
                          item.sortType.value = 1;
                          item.sort();
                        },
                        icon: const Icon(Remix.sort_desc, size: 18),
                        label: const Text("倒序"),
                      ),
              ],
            ),
          ),
          LayoutBuilder(builder: (ctx, constraints) {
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
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: cs.onSurfaceVariant,
                          textStyle: const TextStyle(fontSize: 14),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          minimumSize: const Size.fromHeight(40),
                        ),
                        onPressed: () {
                          item.showAll.value = true;
                        },
                        child: const Icon(Icons.arrow_drop_down),
                      ),
                    );
                  }
                  var chapter = item.chapters[i];

                  return Tooltip(
                    message: chapter.chapterTitle,
                    child: Obx(
                      () => controller.editMode.value
                          ? OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor:
                                    controller.selectItems.contains(chapter)
                                        ? cs.primary
                                        : cs.onSurface,
                                backgroundColor:
                                    controller.selectItems.contains(chapter)
                                        ? cs.primaryContainer
                                            .withValues(alpha: 0.4)
                                        : null,
                                side: controller.selectItems.contains(chapter)
                                    ? BorderSide(color: cs.primary)
                                    : null,
                                textStyle: const TextStyle(fontSize: 14),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                minimumSize: const Size.fromHeight(40),
                              ),
                              onPressed: () {
                                controller.selectItem(chapter);
                              },
                              child: Text(
                                item.chapters[i].chapterTitle,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                              ),
                            )
                          : OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: item.chapters[i].chapterId ==
                                        controller.history.value?.chapterId
                                    ? cs.primary
                                    : cs.onSurface,
                                side: item.chapters[i].chapterId ==
                                        controller.history.value?.chapterId
                                    ? BorderSide(color: cs.primary)
                                    : null,
                                textStyle: const TextStyle(fontSize: 14),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                minimumSize: const Size.fromHeight(40),
                              ),
                              onPressed: () {
                                controller.readChapter(item, chapter);
                              },
                              child: Text(
                                item.chapters[i].chapterTitle,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                    ),
                  );
                },
                crossAxisCount: count,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
            );
          })
        ],
      ),
    );
  }
}
