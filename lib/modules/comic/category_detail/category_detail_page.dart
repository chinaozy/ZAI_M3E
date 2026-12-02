import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/modules/comic/category_detail/category_detail_controller.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/page_grid_view.dart';
import 'package:zai_m3e/widgets/predictive_back_widgets.dart';
import 'package:zai_m3e/widgets/shadow_card.dart';

class CategoryDetailPage extends StatelessWidget {
  final int id;
  final CategoryDetailController controller;
  CategoryDetailPage(this.id, {super.key})
      : controller = Get.put(
          CategoryDetailController(id),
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
            controller.getTitle(),
          ),
        ),
        actions: [
          Builder(
            builder: (BuildContext context) => IconButton.filledTonal(
              icon: const Icon(Remix.filter_line, size: 20),
              tooltip: "筛选",
              onPressed: () {
                Scaffold.of(context).openEndDrawer();
              },
            ),
          ),
          AppStyle.hGap8,
        ],
      ),
      endDrawer: PredictiveBackDrawerWrapper(
        isEndDrawer: true,
        child: Drawer(
          backgroundColor: colorScheme.surfaceContainerLow,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.horizontal(left: Radius.circular(28)),
        ),
        child: Obx(
          () => SafeArea(
            child: ListView.builder(
              padding: AppStyle.edgeInsetsA12.copyWith(top: 12),
              itemCount: controller.filters.length,
              itemBuilder: (context, i) {
                var item = controller.filters[i];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: AppStyle.edgeInsetsV12,
                      child: Text(
                        item.title,
                        style: textTheme.titleMedium?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: item.items
                          .map(
                            (x) => FilterChip(
                              selected: x.tagId == item.selectId.value,
                              label: Text(x.tagName),
                              onSelected: (_) {
                                item.selectId.value = x.tagId;
                                Navigator.pop(context);
                                controller.refreshData();
                              },
                            ),
                          )
                          .toList(),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
      ),
      body: LayoutBuilder(builder: (context, constraints) {
        var count = constraints.maxWidth ~/ 160;
        if (count < 3) count = 3;
        return PageGridView(
          pageController: controller,
          firstRefresh: true,
          crossAxisCount: count,
          padding: AppStyle.edgeInsetsA12,
          mainAxisSpacing: 12,
          crossAxisSpacing: 10,
          itemBuilder: (context, i) {
            var item = controller.list[i];
            final isOngoing = item.status == "连载中";
            return ShadowCard(
              onTap: () {
                AppNavigator.toComicDetail(item.id);
              },
              radius: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      AspectRatio(
                        aspectRatio: 27 / 36,
                        child: NetImage(
                          item.cover ?? "",
                          borderRadius: 16,
                        ),
                      ),
                      if ((item.status ?? "").isNotEmpty)
                        Positioned(
                          right: 6,
                          top: 6,
                          child: Container(
                            decoration: BoxDecoration(
                              color: isOngoing
                                  ? colorScheme.primaryContainer
                                  : colorScheme.tertiaryContainer,
                              borderRadius: AppStyle.radiusFull,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            child: Text(
                              item.status ?? "",
                              style: textTheme.labelSmall?.copyWith(
                                color: isOngoing
                                    ? colorScheme.onPrimaryContainer
                                    : colorScheme.onTertiaryContainer,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  AppStyle.vGap8,
                  Padding(
                    padding: AppStyle.edgeInsetsH8,
                    child: Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        height: 1.2,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Padding(
                    padding: AppStyle.edgeInsetsH8,
                    child: Text(
                      item.authors ?? "",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.2,
                      ),
                    ),
                  ),
                  AppStyle.vGap8,
                ],
              ),
            );
          },
        );
      }),
    );
  }
}
