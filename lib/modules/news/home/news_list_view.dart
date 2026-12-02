import 'package:flutter_swiper_view/flutter_swiper_view.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/utils.dart';
import 'package:zai_m3e/models/news/news_tag_model.dart';
import 'package:zai_m3e/modules/news/home/news_list_controller.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/services/app_settings_service.dart';
import 'package:zai_m3e/widgets/keep_alive_wrapper.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/page_list_view.dart';
import 'package:zai_m3e/widgets/shadow_card.dart';

class NewsListView extends StatelessWidget {
  final NewsTagModel tag;
  final NewsListController controller;
  NewsListView({super.key, required this.tag})
      : controller = Get.put(NewsListController(tag), tag: tag.id.toString());

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return KeepAliveWrapper(
      child: PageListView(
        pageController: controller,
        padding: AppStyle.edgeInsetsH12.copyWith(top: 6, bottom: 16),
        firstRefresh: true,
        separatorBuilder: (context, i) => AppStyle.vGap8,
        header: tag.id == 0 ? buildBanner(context) : null,
        itemBuilder: (context, i) {
          var item = controller.list[i];
          return ShadowCard(
            onTap: () {
              AppNavigator.toNewsDetail(
                newsId: item.articleId.toInt(),
                title: item.title,
                url: item.pageUrl ?? "",
              );
            },
            child: Padding(
              padding: AppStyle.edgeInsetsA12,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  NetImage(
                    item.rowPicUrl ?? "",
                    width: 108,
                    height: 68,
                    borderRadius: 12,
                  ),
                  AppStyle.hGap12,
                  Expanded(
                    child: SizedBox(
                      height: 68,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              item.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ),
                          Text(
                            Utils.formatTimestamp(item.createTime ?? 0),
                            style: textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget buildBanner(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: AppStyle.edgeInsetsB12,
      child: Obx(
        () => ClipRRect(
          borderRadius: AppStyle.radius24,
          child: AspectRatio(
            aspectRatio: 75 / 40,
            child: controller.banners.isEmpty
                ? const SizedBox()
                : NotificationListener<ScrollNotification>(
                    onNotification: (_) => true,
                    child: Swiper(
                      itemWidth: 750,
                      itemHeight: 400,
                      loop: false,
                      physics: const PageScrollPhysics(
                        parent: ClampingScrollPhysics(),
                      ),
                      autoplay: !AppSettingsService.instance.eInkMode.value,
                    itemCount: controller.banners.length,
                    onTap: (i) {
                      controller.openBanner(controller.banners[i]);
                    },
                    itemBuilder: (_, i) => NetImage(
                      controller.banners[i].picUrl,
                      width: 750,
                      height: 400,
                    ),
                    pagination: SwiperCustomPagination(
                      builder:
                          (BuildContext context, SwiperPluginConfig config) {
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
                                    controller
                                        .banners[config.activeIndex].title,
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
                                    color: colorScheme.surface
                                        .withValues(alpha: 0.72),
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
}
