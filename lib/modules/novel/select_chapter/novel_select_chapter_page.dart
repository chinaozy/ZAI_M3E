import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/models/novel/novel_detail_model.dart';

import 'package:zai_m3e/modules/novel/select_chapter/novel_select_chapter_controller.dart';
import 'package:zai_m3e/services/novel_download_service.dart';
import 'package:zai_m3e/widgets/status/app_error_widget.dart';
import 'package:zai_m3e/widgets/status/app_loadding_widget.dart';
import 'package:get/get.dart';
import 'package:remixicon/remixicon.dart';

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
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
        itemCount: controller.volumes.length,
        itemBuilder: (_, i) {
          var item = controller.volumes[i];
          return _buildChapters(context, item);
        },
      ),
    );
  }

  Widget _buildChapters(BuildContext context, NovelDetailVolume item) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Obx(
      () {
        var volume = controller.selectIds[item.volumeId]!;
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          elevation: 0,
          color: cs.surfaceContainerLow,
          shape: RoundedRectangleBorder(borderRadius: AppStyle.radius16),
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            shape: const Border(),
            collapsedShape: const Border(),
            title: Text(
              "${item.volumeName}(共${item.chapters.length}话)",
              style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            leading: SizedBox(
              width: 40,
              child: Checkbox(
                value: volume.length == item.chapters.length,
                onChanged: (e) {
                  if (e!) {
                    volume.addAll(
                      item.chapters
                          .where((x) => !NovelDownloadService.instance.downloadIds
                              .contains(
                                  "${novelId}_${x.volumeId}_${x.chapterId}"))
                          .map((e) => e.chapterId),
                    );
                  } else {
                    volume.clear();
                  }
                },
              ),
            ),
            children: item.chapters
                .map(
                  (chapter) => CheckboxListTile(
                    value: volume.contains(chapter.chapterId),
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      chapter.chapterName,
                      style: tt.titleSmall,
                    ),
                    enabled: !NovelDownloadService.instance.downloadIds.contains(
                        "${novelId}_${chapter.volumeId}_${chapter.chapterId}"),
                    subtitle: NovelDownloadService.instance.downloadIds.contains(
                            "${novelId}_${chapter.volumeId}_${chapter.chapterId}")
                        ? const Text("已下载")
                        : null,
                    onChanged: (e) {
                      if (e!) {
                        volume.add(chapter.chapterId);
                      } else {
                        volume.remove(chapter.chapterId);
                      }
                    },
                  ),
                )
                .toList(),
          ),
        );
      },
    );
  }
}
