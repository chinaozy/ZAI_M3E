import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/utils.dart';
import 'package:zai_m3e/modules/comic/detail/comic_detail_controller.dart';
import 'package:zai_m3e/services/app_settings_service.dart';
import 'package:zai_m3e/widgets/expandable_selectable_text.dart';
import 'package:zai_m3e/widgets/m3e_menu_utils.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/shadow_card.dart';
import 'package:zai_m3e/widgets/status/app_error_widget.dart';
import 'package:zai_m3e/widgets/status/app_loadding_widget.dart';

class ComicDetailPage extends StatelessWidget {
  final int id;
  final ComicDetailControler controller;
  ComicDetailPage(this.id, {super.key})
      : controller = Get.put(
          ComicDetailControler(id),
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
            controller.detail.value.title.isEmpty
                ? "漫画详情"
                : controller.detail.value.title,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Obx(() {
              final fav = controller.favorited.value;
              final labels = [
                fav ? "取消本机收藏" : "本机收藏",
                "下载",
                "分享",
              ];
              return M3EPopupMenuButton<String>(
                tooltip: "更多",
                triggerStyle: M3EButtonStyle.text,
                icon: const Icon(Icons.more_vert_rounded),
                style: compactMenuStyle(context, labels, hasLeadingIcon: true),
                onSelected: (v) {
                  if (v == 'favorite') {
                    fav ? controller.cancelFavorite() : controller.favorite();
                  } else if (v == 'download') {
                    controller.download();
                  } else if (v == 'share') {
                    controller.share();
                  }
                },
                itemBuilder: (_) => [
                  M3EPopupMenuItem<String>(
                    value: 'favorite',
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          fav ? Remix.star_fill : Remix.star_line,
                          size: 18,
                          color: fav
                              ? colorScheme.primary
                              : colorScheme.onSurfaceVariant,
                        ),
                        AppStyle.hGap12,
                        Text(fav ? "取消本机收藏" : "本机收藏"),
                      ],
                    ),
                  ),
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
              );
            }),
          ),
        ],
      ),
      body: Stack(
        children: [
          Obx(
            () => Offstage(
              offstage: controller.detail.value.id == 0,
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
              offstage: controller.detail.value.id == 0,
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
            Stack(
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
                            controller.detail.value.title,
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
                                        e.tagName,
                                        style: textTheme.labelMedium?.copyWith(
                                          color:
                                              colorScheme.onSecondaryContainer,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                          _buildInfoItems(
                            context,
                            iconData: Remix.hashtag,
                            children: controller.detail.value.types
                                .map(
                                  (e) => InkWell(
                                    borderRadius: AppStyle.radiusFull,
                                    onTap: () => controller.toCategoryDetail(e),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            colorScheme.surfaceContainerHighest,
                                        borderRadius: AppStyle.radiusFull,
                                      ),
                                      child: Text(
                                        e.tagName,
                                        style: textTheme.labelMedium?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                          _buildInfo(
                            context,
                            title:
                                "${Utils.formatTimestampToDate(controller.detail.value.lastUpdatetime)}  ${controller.detail.value.status.map((e) => e.tagName).join("/")}",
                            iconData: Icons.schedule,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Obx(
                  () => Positioned(
                    right: 0,
                    top: 0,
                    child: Offstage(
                      offstage: !controller.detail.value.isVip,
                      child: Image.asset(
                        "assets/images/vip_comic.png",
                        width: 36,
                        height: 36,
                      ),
                    ),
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
                    text: controller.detail.value.description,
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
    return Column(
      children: controller.detail.value.volumes.isEmpty
          ? [
              Padding(
                padding: AppStyle.edgeInsetsA24,
                child: Text(
                  "(～￣▽￣)～\n没有可阅读的章节\n漫画可能已下架或您没有阅读的权限",
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            ]
          : controller.detail.value.volumes
              .map(
                (item) => Obx(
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
                                  color: colorScheme.onSurface,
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
                            itemCount:
                                (item.showMoreButton && !item.showAll.value)
                                    ? 15
                                    : item.chapters.length,
                            itemBuilder: (_, i) {
                              if (item.showMoreButton &&
                                  !item.showAll.value &&
                                  i == 14) {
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
                              final isCurrent = chapter.chapterId ==
                                  controller.history.value?.chapterId;
                              return Tooltip(
                                message: chapter.chapterTitle,
                                child: Obx(
                                  () {
                                    final current = chapter.chapterId ==
                                        controller.history.value?.chapterId;
                                    return Stack(
                                      children: [
                                        Material(
                                          color: current
                                              ? colorScheme.primaryContainer
                                              : colorScheme.surfaceContainer,
                                          borderRadius: AppStyle.radius12,
                                          clipBehavior: Clip.antiAlias,
                                          child: InkWell(
                                            borderRadius: AppStyle.radius12,
                                            onTap: () {
                                              controller.readChapter(
                                                  item, chapter);
                                            },
                                            child: Container(
                                              height: 42,
                                              alignment: Alignment.center,
                                              padding: AppStyle.edgeInsetsH8,
                                              child: Text(
                                                chapter.chapterTitle,
                                                maxLines: 1,
                                                textAlign: TextAlign.center,
                                                overflow: TextOverflow.ellipsis,
                                                style: textTheme.labelLarge
                                                    ?.copyWith(
                                                  color: current
                                                      ? colorScheme
                                                          .onPrimaryContainer
                                                      : colorScheme.onSurface,
                                                  fontWeight: current || isCurrent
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
                                  },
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
                ),
              )
              .toList(),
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
