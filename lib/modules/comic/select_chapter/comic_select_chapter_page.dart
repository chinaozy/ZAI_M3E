import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/models/comic/detail_info.dart';
import 'package:zai_m3e/modules/comic/select_chapter/comic_select_chapter_controller.dart';
import 'package:zai_m3e/services/comic_download_service.dart';
import 'package:zai_m3e/widgets/status/app_error_widget.dart';
import 'package:zai_m3e/widgets/status/app_loadding_widget.dart';

class ComicSelectChapterPage extends StatelessWidget {
  final int comicId;
  final ComicSelectChapterController controller;
  ComicSelectChapterPage(this.comicId, {super.key})
      : controller = Get.put(
          ComicSelectChapterController(comicId),
          tag: DateTime.now().millisecondsSinceEpoch.toString(),
        );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("选择下载章节"),
        actions: [
          Padding(
            padding: AppStyle.edgeInsetsR8,
            child: M3EButton(
              style: M3EButtonStyle.tonal,
              size: M3EButtonSize.xs,
              onPressed: controller.toDownloadManage,
              child: const Text("下载管理"),
            ),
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
          Positioned(
            left: 16,
            right: 16,
            bottom: 16 + AppStyle.bottomBarHeight,
            child: Center(
              child: M3EHorizontalFloatingToolbar(
                expanded: true,
                content: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    M3EButton.icon(
                      style: M3EButtonStyle.text,
                      size: M3EButtonSize.sm,
                      onPressed: controller.selectAll,
                      icon: const Icon(Remix.checkbox_line, size: 18),
                      label: const Text("全选"),
                    ),
                    M3EButton.icon(
                      style: M3EButtonStyle.text,
                      size: M3EButtonSize.sm,
                      onPressed: controller.cleanAll,
                      icon: const Icon(Remix.checkbox_blank_line, size: 18),
                      label: const Text("清空"),
                    ),
                    Obx(
                      () => M3EButton.icon(
                        style: M3EButtonStyle.filled,
                        size: M3EButtonSize.sm,
                        onPressed: controller.startDownload,
                        icon: const Icon(Remix.download_line, size: 18),
                        label: Text("下载(${controller.chapterIds.length})"),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVolumes(BuildContext context) {
    return Obx(
      () => ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(12, 8, 12, 96 + AppStyle.bottomBarHeight),
        itemCount: controller.volumes.length,
        itemBuilder: (_, i) {
          var item = controller.volumes[i];
          return _buildChapters(context, item);
        },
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
            padding: AppStyle.edgeInsetsV8,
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
                  var chapter = item.chapters[i];

                  return Tooltip(
                    message: chapter.chapterTitle,
                    child: Obx(() {
                      final isDownloaded = ComicDownloadService
                          .instance.downloadIds
                          .contains("${comicId}_${chapter.chapterId}");
                      final isSelected =
                          controller.chapterIds.contains(chapter.chapterId);
                      return Stack(
                        children: [
                          Material(
                            color: isDownloaded
                                ? colorScheme.surfaceContainerHighest
                                    .withValues(alpha: 0.45)
                                : isSelected
                                    ? colorScheme.primaryContainer
                                    : colorScheme.surfaceContainer,
                            borderRadius: AppStyle.radius12,
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              borderRadius: AppStyle.radius12,
                              onTap: isDownloaded
                                  ? null
                                  : () => controller.selectItem(chapter),
                              child: Container(
                                height: 42,
                                alignment: Alignment.center,
                                padding: AppStyle.edgeInsetsH8,
                                child: Text(
                                  chapter.chapterTitle,
                                  textAlign: TextAlign.center,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.labelLarge?.copyWith(
                                    color: isDownloaded
                                        ? colorScheme.onSurface
                                            .withValues(alpha: 0.38)
                                        : isSelected
                                            ? colorScheme.onPrimaryContainer
                                            : colorScheme.onSurface,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 0,
                            top: 0,
                            child: Offstage(
                              offstage: !chapter.isVip,
                              child: Image.asset(
                                "assets/images/vip_chapter.png",
                                height: 16,
                              ),
                            ),
                          ),
                        ],
                      );
                    }),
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
