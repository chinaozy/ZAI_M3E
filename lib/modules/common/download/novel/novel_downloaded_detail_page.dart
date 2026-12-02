import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/models/novel/novel_detail_model.dart';
import 'package:zai_m3e/modules/common/download/novel/novel_downloaded_detail_controller.dart';

import 'package:zai_m3e/services/novel_download_service.dart';
import 'package:get/get.dart';
import 'package:remixicon/remixicon.dart';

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
    return Scaffold(
      appBar: AppBar(
        title: Text(info.novelName),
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

  Widget _buildChapters(BuildContext context, NovelDetailVolume item) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: AppStyle.edgeInsetsV8,
          child: Row(children: [
            Expanded(
              child: Text(
                "${item.volumeName}(共${item.chapters.length}话)",
                style: tt.titleSmall,
              ),
            ),
          ]),
        ),
        ListView.separated(
            itemCount: item.chapters.length,
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            separatorBuilder: (_, i) => Divider(
                  height: 1,
                  color: cs.outlineVariant,
                ),
            itemBuilder: (_, i) {
              var chapter = item.chapters[i];

              return Obx(
                () => controller.editMode.value
                    ? CheckboxListTile(
                        title: Text(
                          chapter.chapterName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tt.bodyMedium?.copyWith(
                            color: controller.history.value?.chapterId ==
                                    chapter.chapterId
                                ? cs.primary
                                : null,
                          ),
                        ),
                        contentPadding: AppStyle.edgeInsetsA4,
                        visualDensity: const VisualDensity(
                            vertical: VisualDensity.minimumDensity),
                        value: controller.selectItems.contains(chapter),
                        onChanged: (e) {
                          controller.selectItem(chapter);
                        },
                      )
                    : ListTile(
                        title: Text(
                          chapter.chapterName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tt.bodyMedium?.copyWith(
                            color: controller.history.value?.chapterId ==
                                    chapter.chapterId
                                ? cs.primary
                                : null,
                          ),
                        ),
                        contentPadding: AppStyle.edgeInsetsA4,
                        visualDensity: const VisualDensity(
                            vertical: VisualDensity.minimumDensity),
                        onTap: () {
                          controller.readChapter(item, chapter);
                        },
                      ),
              );
            })
        // LayoutBuilder(builder: (ctx, constraints) {
        //   var count = constraints.maxWidth ~/ 160;
        //   if (count < 3) count = 3;

        //   return MasonryGridView.count(
        //     shrinkWrap: true,
        //     padding: EdgeInsets.zero,
        //     physics: const NeverScrollableScrollPhysics(),
        //     itemCount: item.chapters.length,
        //     itemBuilder: (_, i) {
        //       var chapter = item.chapters[i];

        //       return Tooltip(
        //         message: chapter.chapterName,
        //         child: Obx(
        //           () => controller.editMode.value
        //               ? OutlinedButton(
        //                   style: OutlinedButton.styleFrom(
        //                     foregroundColor:
        //                         controller.selectItems.contains(chapter)
        //                             ? Colors.blue
        //                             : Get.textTheme.bodyMedium!.color,
        //                     side: controller.selectItems.contains(chapter)
        //                         ? const BorderSide(color: Colors.blue)
        //                         : null,
        //                     textStyle: const TextStyle(fontSize: 14),
        //                     tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        //                     minimumSize: const Size.fromHeight(40),
        //                   ),
        //                   onPressed: () {
        //                     controller.selectItem(chapter);
        //                   },
        //                   child: Text(
        //                     item.chapters[i].chapterName,
        //                     textAlign: TextAlign.center,
        //                     overflow: TextOverflow.ellipsis,
        //                   ),
        //                 )
        //               : OutlinedButton(
        //                   style: OutlinedButton.styleFrom(
        //                     foregroundColor: item.chapters[i].chapterId ==
        //                             controller.history.value?.chapterId
        //                         ? Colors.blue
        //                         : Get.textTheme.bodyMedium!.color,
        //                     textStyle: const TextStyle(fontSize: 14),
        //                     tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        //                     minimumSize: const Size.fromHeight(40),
        //                   ),
        //                   onPressed: () {
        //                     controller.readChapter(item, chapter);
        //                   },
        //                   child: Text(
        //                     item.chapters[i].chapterName,
        //                     textAlign: TextAlign.center,
        //                     overflow: TextOverflow.ellipsis,
        //                   ),
        //                 ),
        //         ),
        //       );
        //     },
        //     crossAxisCount: count,
        //     crossAxisSpacing: 8,
        //     mainAxisSpacing: 8,
        //   );
        // })
      ],
    );
  }
}
