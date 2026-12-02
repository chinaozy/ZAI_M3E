import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:flutter_swiper_view/flutter_swiper_view.dart';
import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/models/novel/recommend_model.dart';
import 'package:zai_m3e/modules/novel/home/recommend/novel_recommend_controller.dart';
import 'package:zai_m3e/services/app_settings_service.dart';
import 'package:zai_m3e/widgets/keep_alive_wrapper.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/page_list_view.dart';
import 'package:zai_m3e/widgets/refresh_until_widget.dart';

class NovelRecommendView extends StatelessWidget {
  final NovelRecommendController controller;
  NovelRecommendView({super.key})
      : controller = Get.put(NovelRecommendController());

  @override
  Widget build(BuildContext context) {
    return KeepAliveWrapper(
      child: PageListView(
        pageController: controller,
        padding: AppStyle.edgeInsetsH12.copyWith(top: 6, bottom: 16),
        firstRefresh: true,
        loadMore: false,
        showPageLoadding: true,
        itemBuilder: (context, i) {
          var item = controller.list[i];
          if (item.categoryId == 57) {
            return buildBanner(context, item);
          }
          //我的订阅
          if (item.categoryId == 49) {
            return buildCard(
              context,
              child: buildTreeColumnGridView(context, item.data),
              title: item.title.toString(),
              action: buildShowMore(onTap: controller.toMySubscribe),
            );
          }

          Widget? action;
          if (item.categoryId == 58) {
            action = buildShowMore(onTap: controller.toLatest);
          }
          return buildCard(
            context,
            child: buildTreeColumnGridView(context, item.data),
            title: item.title.toString(),
            action: action,
          );
        },
      ),
    );
  }

  Widget buildCard(
    BuildContext context, {
    required Widget child,
    required String title,
    Widget? action,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                if (action != null) action,
              ],
            ),
          ),
          AppStyle.vGap4,
          child,
        ],
      ),
    );
  }

  Widget buildShowMore({required Function() onTap}) {
    return M3EButton.icon(
      style: M3EButtonStyle.tonal,
      size: M3EButtonSize.xs,
      onPressed: onTap,
      icon: const Icon(Remix.arrow_right_s_line, size: 16),
      label: const Text("查看更多"),
    );
  }

  Widget buildRefresh({required Future Function() onRefresh}) {
    return RefreshUntilWidget(onRefresh: onRefresh, text: "换一批");
  }

  Widget buildBanner(BuildContext context, NovelRecommendModel item) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: AppStyle.edgeInsetsB12,
      child: Obx(
        () => ClipRRect(
          borderRadius: AppStyle.radius24,
          child: AspectRatio(
            aspectRatio: 7.5 / 4,
            child: NotificationListener<ScrollNotification>(
              onNotification: (_) => true,
              child: Swiper(
                itemWidth: 750,
                itemHeight: 400,
                loop: false,
                physics: const PageScrollPhysics(
                  parent: ClampingScrollPhysics(),
                ),
                autoplay: !AppSettingsService.instance.eInkMode.value,
              itemCount: item.data.length,
              itemBuilder: (_, i) => NetImage(
                item.data[i].cover,
                width: 750,
                height: 400,
              ),
              onTap: (i) {
                controller.openDetail(item.data[i]);
              },
              pagination: SwiperCustomPagination(
                builder: (BuildContext context, SwiperPluginConfig config) {
                  return Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(14, 18, 14, 10),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black54,
                            Colors.transparent,
                          ],
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Text(
                              item.data[config.activeIndex].title,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          AppStyle.hGap8,
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.surface.withValues(alpha: 0.72),
                              borderRadius: AppStyle.radiusFull,
                            ),
                            child: PageIndicator(
                              controller: config.pageController!,
                              count: config.itemCount,
                              size: 8,
                              color: colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.45),
                              activeColor: colorScheme.primary,
                              layout: PageIndicatorLayout.SCALE,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            ),
          ),
        ),
      ),
    );
  }

  Widget buildTreeColumnGridView(
      BuildContext context, List<NovelRecommendItemModel> items) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    return MasonryGridView.count(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      mainAxisSpacing: 12,
      crossAxisSpacing: 10,
      itemCount: items.length,
      itemBuilder: (_, i) {
        var item = items[i];
        return InkWell(
          onTap: () => controller.openDetail(item),
          borderRadius: AppStyle.radius12,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: AppStyle.radius12,
                child: AspectRatio(
                  aspectRatio: 27 / 36,
                  child: NetImage(
                    item.cover,
                    width: 270,
                    height: 360,
                  ),
                ),
              ),
              AppStyle.vGap8,
              Text(
                item.title,
                maxLines: 1,
                style: textTheme.bodyMedium?.copyWith(
                  height: 1.2,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                item.subTitle ?? item.status ?? '',
                maxLines: 1,
                style: textTheme.bodySmall?.copyWith(
                  height: 1.2,
                  color: colorScheme.onSurfaceVariant,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              AppStyle.vGap4,
            ],
          ),
        );
      },
    );
  }
}
