import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/models/comic/search_item.dart';
import 'package:zai_m3e/modules/comic/search/comic_search_controller.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/widgets/info_icon_row.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/page_list_view.dart';
import 'package:zai_m3e/widgets/predictive_back_widgets.dart';
import 'package:zai_m3e/widgets/recent_search_section.dart';
import 'package:zai_m3e/widgets/shadow_card.dart';

class ComicSearchPage extends StatelessWidget {
  final String keyword;
  final ComicSearchController controller;
  ComicSearchPage({this.keyword = "", super.key})
      : controller = Get.put(ComicSearchController(keyword));

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 12,
        toolbarHeight: 68,
        title: Row(
          children: [
            Expanded(
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHigh,
                  borderRadius: AppStyle.radiusFull,
                ),
                child: TextField(
                  controller: controller.searchController,
                  autofocus: true,
                  textAlignVertical: TextAlignVertical.center,
                  decoration: InputDecoration(
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintText: "搜索漫画",
                    contentPadding: EdgeInsets.zero,
                    prefixIcon: IconButton(
                      onPressed: AppNavigator.closePage,
                      icon: const Icon(Icons.arrow_back),
                    ),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ValueListenableBuilder<TextEditingValue>(
                          valueListenable: controller.searchController,
                          builder: (_, value, _) {
                            if (value.text.isEmpty) {
                              return const SizedBox.shrink();
                            }
                            return IconButton(
                              tooltip: "清除输入",
                              onPressed: controller.clearInput,
                              icon: const Icon(Icons.close_rounded, size: 20),
                            );
                          },
                        ),
                        IconButton(
                          tooltip: "搜索",
                          onPressed: controller.submit,
                          icon: const Icon(Remix.search_line),
                        ),
                      ],
                    ),
                  ),
                  onChanged: (val) {
                    if (val.trim().isEmpty && !controller.showHotWord.value) {
                      controller.clearInput();
                    }
                  },
                  onSubmitted: (e) {
                    controller.submit();
                  },
                ),
              ),
            ),
            AppStyle.hGap8,
            Obx(() {
              final enabled = controller.settings.comicAdvancedSearch.value;
              final activeCount = controller.selectedTagBits.length;
              return Badge(
                isLabelVisible: enabled && activeCount > 0,
                label: Text("$activeCount"),
                child: Material(
                  color: enabled
                      ? colorScheme.primaryContainer
                      : colorScheme.surfaceContainerHigh,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _showAdvancedSearchDrawer(context),
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: Tooltip(
                        message: "高级搜索与筛选",
                        child: Icon(
                          enabled ? Remix.filter_fill : Remix.filter_line,
                          size: 20,
                          color: enabled
                              ? colorScheme.onPrimaryContainer
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
      body: Column(
        children: [
          Obx(
            () => controller.settings.comicAdvancedSearch.value &&
                    controller.indexService.isLoading.value
                ? const LinearProgressIndicator(minHeight: 2)
                : const SizedBox.shrink(),
          ),
          Expanded(
            child: Obx(() {
              if (controller.showHotWord.value) {
                return RecentSearchSection(
                  history: controller.searchHistory.toList(),
                  onTapKeyword: controller.searchByHistory,
                  onDeleteKeyword: controller.removeHistory,
                  onClearAll: controller.clearHistory,
                );
              }
              final hasSelectedTags =
                  controller.settings.comicAdvancedSearch.value &&
                      controller.selectedTagBits.isNotEmpty;
              return PageListView(
                pageController: controller,
                padding: AppStyle.edgeInsetsH12.copyWith(top: 6, bottom: 16),
                firstRefresh: false,
                showPageLoadding: true,
                emptyExtraAction: hasSelectedTags
                    ? M3EButton.icon(
                        style: M3EButtonStyle.outlined,
                        size: M3EButtonSize.sm,
                        onPressed: controller.clearTags,
                        icon: const Icon(Remix.filter_off_line, size: 18),
                        label: const Text("清除标签筛选"),
                      )
                    : null,
                separatorBuilder: (context, i) => AppStyle.vGap8,
                itemBuilder: (context, i) {
                  var item = controller.list[i];
                  return buildItem(context, item);
                },
              );
            }),
          ),
        ],
      ),
    );
  }

  void _showAdvancedSearchDrawer(BuildContext context) {
    showPredictiveM3EModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final colorScheme = Theme.of(sheetContext).colorScheme;
        final textTheme = Theme.of(sheetContext).textTheme;
        return M3EBottomSheet(
          title: const Text("高级搜索"),
          actions: [
            IconButton(
              onPressed: () => Navigator.of(sheetContext).pop(),
              icon: const Icon(Icons.close),
            ),
          ],
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.72,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 16),
              child: Obx(() {
                final enabled = controller.settings.comicAdvancedSearch.value;
                final isLoading = controller.indexService.isLoading.value;
                final errorMsg = controller.indexService.errorMessage.value;
                final statusText = controller.indexService.statusText.value;
                final tags = controller.indexService.tags;
                final selectedBits = controller.selectedTagBits;
                final sortMode = controller.sortMode.value;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    M3ESegmentedColumn(
                      outerRadius: 20,
                      innerRadius: 4,
                      gap: 3,
                      padding: EdgeInsets.zero,
                      children: [
                        SwitchListTile(
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 16),
                          value: enabled,
                          onChanged: controller.toggleAdvancedSearch,
                          title: const Text("启用高级搜索"),
                          subtitle: const Text("全量离线索引检索，支持标签筛选与排序"),
                        ),
                      ],
                    ),
                    if (enabled) ...[
                      if (isLoading) ...[
                        AppStyle.vGap12,
                        const LinearProgressIndicator(),
                        AppStyle.vGap4,
                        Text(
                          statusText.isEmpty ? "正在加载全量索引…" : statusText,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ] else if (errorMsg.isNotEmpty) ...[
                        AppStyle.vGap12,
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                "索引加载失败：$errorMsg",
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(
                                  color: colorScheme.error,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: controller.retryLoadIndex,
                              child: const Text("重试"),
                            ),
                          ],
                        ),
                      ],
                      AppStyle.vGap12,
                      Text(
                        "排序方式",
                        style: textTheme.labelLarge?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      AppStyle.vGap8,
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text("相关性"),
                            selected: sortMode == 'relevance',
                            onSelected: (_) =>
                                controller.setSortMode('relevance'),
                          ),
                          ChoiceChip(
                            label: const Text("上架时间从新到旧"),
                            selected: sortMode == 'id_desc',
                            onSelected: (_) => controller.setSortMode('id_desc'),
                          ),
                          ChoiceChip(
                            label: const Text("上架时间从旧到新"),
                            selected: sortMode == 'id_asc',
                            onSelected: (_) => controller.setSortMode('id_asc'),
                          ),
                        ],
                      ),
                      AppStyle.vGap12,
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              "按漫画标签筛选",
                              style: textTheme.labelLarge?.copyWith(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (selectedBits.isNotEmpty)
                            TextButton(
                              onPressed: controller.clearTags,
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                              ),
                              child: Text("清除(${selectedBits.length})"),
                            ),
                        ],
                      ),
                      AppStyle.vGap8,
                      if (tags.isEmpty)
                        Text(
                          isLoading ? "标签加载中…" : "暂无可用标签",
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: tags.map((tag) {
                            final selected = selectedBits.contains(tag.bit);
                            return FilterChip(
                              label: Text(tag.name),
                              selected: selected,
                              onSelected: (_) => controller.toggleTag(tag.bit),
                            );
                          }).toList(),
                        ),
                    ],
                  ],
                );
              }),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusBadge(
    BuildContext context, {
    required String label,
    required Color backgroundColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AppStyle.radius8,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
              fontSize: 10.5,
            ),
      ),
    );
  }

  Widget buildItem(BuildContext context, SearchComicItem item) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hasStatusBadges = item.needLogin || item.isHidden || item.isLocked;
    return ShadowCard(
      onTap: () {
        AppNavigator.toComicDetail(item.comicId);
      },
      child: Padding(
        padding: AppStyle.edgeInsetsA12,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            NetImage(
              item.cover,
              width: 80,
              height: 110,
              borderRadius: 12,
            ),
            AppStyle.hGap12,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  if (hasStatusBadges) ...[
                    AppStyle.vGap4,
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (item.needLogin)
                          _buildStatusBadge(
                            context,
                            label: "需要登录",
                            backgroundColor: colorScheme.secondaryContainer,
                            textColor: colorScheme.onSecondaryContainer,
                          ),
                        if (item.isHidden)
                          _buildStatusBadge(
                            context,
                            label: "隐藏漫画",
                            backgroundColor: colorScheme.tertiaryContainer,
                            textColor: colorScheme.onTertiaryContainer,
                          ),
                        if (item.isLocked)
                          _buildStatusBadge(
                            context,
                            label: "已下架",
                            backgroundColor: colorScheme.errorContainer,
                            textColor: colorScheme.onErrorContainer,
                          ),
                      ],
                    ),
                  ],
                  AppStyle.vGap4,
                  InfoIconRow(
                    icon: Remix.user_smile_line,
                    iconSize: 15,
                    text: item.author.isEmpty ? "未知作者" : item.author,
                    textStyle: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (item.tags.isNotEmpty) ...[
                    AppStyle.vGap4,
                    InfoIconRow(
                      icon: Remix.price_tag_3_line,
                      text: item.tags,
                      textStyle: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  if (item.lastChapterName.isNotEmpty) ...[
                    AppStyle.vGap4,
                    InfoIconRow(
                      icon: item.lastChapterName.startsWith("ID: ")
                          ? Remix.hashtag
                          : Remix.book_open_line,
                      iconColor: colorScheme.primary,
                      text: item.lastChapterName,
                      textStyle: textTheme.bodySmall?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
