import 'dart:math' as math;

import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/utils.dart';
import 'package:zai_m3e/models/comic/special_model.dart';
import 'package:zai_m3e/modules/comic/home/comic_home_controller.dart';
import 'package:zai_m3e/modules/comic/home/special/comic_special_controller.dart';
import 'package:zai_m3e/widgets/keep_alive_wrapper.dart';
import 'package:zai_m3e/widgets/m3e_pill_tab_bar.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/page_list_view.dart';
import 'package:zai_m3e/widgets/shadow_card.dart';

class NestedTabLeftEdgeSwipeBridge extends StatefulWidget {
  final TabController tabController;
  final VoidCallback onLeftEdgeSwipe;
  final Widget child;
  final double triggerOverscroll;

  const NestedTabLeftEdgeSwipeBridge({
    super.key,
    required this.tabController,
    required this.onLeftEdgeSwipe,
    required this.child,
    this.triggerOverscroll = 48.0,
  });

  @override
  State<NestedTabLeftEdgeSwipeBridge> createState() =>
      _NestedTabLeftEdgeSwipeBridgeState();
}

class _NestedTabLeftEdgeSwipeBridgeState
    extends State<NestedTabLeftEdgeSwipeBridge> {
  double _leftEdgeOverscroll = 0.0;
  bool _handedOff = false;

  void _reset() {
    _leftEdgeOverscroll = 0.0;
    _handedOff = false;
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.depth != 0 ||
            notification.metrics.axis != Axis.horizontal) {
          return false;
        }
        if (notification is ScrollStartNotification ||
            notification is ScrollEndNotification) {
          _reset();
          return false;
        }
        if (widget.tabController.index != 0 || _handedOff) {
          return false;
        }
        if (notification is OverscrollNotification &&
            notification.overscroll < 0 &&
            notification.dragDetails != null) {
          _leftEdgeOverscroll += -notification.overscroll;
        } else if (notification is ScrollUpdateNotification &&
            notification.dragDetails != null &&
            notification.metrics.pixels <
                notification.metrics.minScrollExtent) {
          _leftEdgeOverscroll = math.max(
            _leftEdgeOverscroll,
            notification.metrics.minScrollExtent - notification.metrics.pixels,
          );
        }
        if (_leftEdgeOverscroll >= widget.triggerOverscroll) {
          _handedOff = true;
          widget.onLeftEdgeSwipe();
        }
        return false;
      },
      child: widget.child,
    );
  }
}

class ComicSpecialView extends StatelessWidget {
  final ComicSpecialController controller;
  ComicSpecialView({super.key})
      : controller = Get.put(ComicSpecialController());

  void _switchToPreviousHomeTab() {
    if (!Get.isRegistered<ComicHomeController>()) {
      return;
    }
    final homeTabController = Get.find<ComicHomeController>().tabController;
    if (homeTabController.index > 0) {
      homeTabController.animateTo(homeTabController.index - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    return KeepAliveWrapper(
      child: Column(
        children: [
          M3EPillTabBar(
            controller: controller.tabController,
            isScrollable: false,
            padding: AppStyle.edgeInsetsH12.copyWith(top: 2, bottom: 6),
            labelPadding: const EdgeInsets.symmetric(horizontal: 4),
            height: 44,
            tabs: controller.categories
                .map(
                  (category) => Tab(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        category.label,
                        maxLines: 1,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          Expanded(
            child: NestedTabLeftEdgeSwipeBridge(
              tabController: controller.tabController,
              onLeftEdgeSwipe: _switchToPreviousHomeTab,
              child: TabBarView(
                controller: controller.tabController,
                children: controller.categories
                    .map(
                      (category) => _ComicSpecialCategoryListView(
                        category: category,
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ComicSpecialCategoryListView extends StatelessWidget {
  final ComicSpecialCategory category;
  final ComicSpecialListController controller;

  _ComicSpecialCategoryListView({required this.category})
      : controller = Get.put(
          ComicSpecialListController(category),
          tag: category.name,
        );

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    return KeepAliveWrapper(
      child: PageListView(
        pageController: controller,
        firstRefresh: true,
        showPageLoadding: false,
        padding: AppStyle.edgeInsetsA12.copyWith(top: 6),
        separatorBuilder: (context, i) => AppStyle.vGap12,
        itemBuilder: (context, i) {
          final item = controller.list[i];
          final dateText = item.createTime > 0
              ? Utils.formatTimestampToDate(item.createTime)
              : '';
          return ShadowCard(
            onTap: () => controller.toDetail(item),
            radius: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 710 / 284,
                  child: NetImage(
                    item.cover,
                    width: 710,
                    height: 284,
                  ),
                ),
                Padding(
                  padding: AppStyle.edgeInsetsA12,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.title,
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ),
                          if (dateText.isNotEmpty) ...[
                            AppStyle.hGap8,
                            Text(
                              dateText,
                              style: textTheme.labelMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (item.summary.isNotEmpty) ...[
                        AppStyle.vGap4,
                        Text(
                          item.summary,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
