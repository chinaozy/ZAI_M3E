import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/models/novel/search_model.dart';
import 'package:zai_m3e/modules/novel/search/novel_search_controller.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/page_list_view.dart';
import 'package:zai_m3e/widgets/recent_search_section.dart';
import 'package:zai_m3e/widgets/shadow_card.dart';

class NovelSearchPage extends StatelessWidget {
  final String keyword;
  final NovelSearchController controller;
  NovelSearchPage({this.keyword = "", super.key})
      : controller = Get.put(NovelSearchController(keyword));

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 12,
        toolbarHeight: 68,
        title: Container(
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
              hintText: "搜索轻小说",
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
      body: Obx(
        () => controller.showHotWord.value
            ? RecentSearchSection(
                history: controller.searchHistory.toList(),
                onTapKeyword: controller.searchByHistory,
                onDeleteKeyword: controller.removeHistory,
                onClearAll: controller.clearHistory,
              )
            : PageListView(
                pageController: controller,
                padding: AppStyle.edgeInsetsH12.copyWith(top: 6, bottom: 16),
                firstRefresh: false,
                showPageLoadding: true,
                separatorBuilder: (context, i) => AppStyle.vGap8,
                itemBuilder: (context, i) {
                  var item = controller.list[i];
                  return buildItem(context, item);
                },
              ),
      ),
    );
  }

  Widget buildItem(BuildContext context, NovelSearchModel item) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return ShadowCard(
      onTap: () {
        AppNavigator.toNovelDetail(item.id);
      },
      child: Padding(
        padding: AppStyle.edgeInsetsA12,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            NetImage(
              item.cover ?? "",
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
                  AppStyle.vGap4,
                  Row(
                    children: [
                      Icon(
                        Remix.user_smile_line,
                        color: colorScheme.onSurfaceVariant,
                        size: 15,
                      ),
                      AppStyle.hGap4,
                      Expanded(
                        child: Text(
                          item.authors ?? "",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  AppStyle.vGap4,
                  Text(
                    item.types ?? "",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  AppStyle.vGap4,
                  Text(
                    item.lastName ?? "",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
