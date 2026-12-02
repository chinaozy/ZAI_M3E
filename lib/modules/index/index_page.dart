import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/modules/common/empty_page.dart';
import 'package:zai_m3e/modules/index/index_controller.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/routes/app_pages.dart';
import 'package:zai_m3e/services/app_settings_service.dart';
import 'package:zai_m3e/widgets/animated_indexed_stack.dart';
import 'package:zai_m3e/widgets/predictive_back_widgets.dart';

class IndexPage extends GetView<IndexController> {
  const IndexPage({super.key});

  @override
  Widget build(BuildContext context) {
    final content = _buildContentNavigator();
    final indexStack = _buildIndexStack();
    return OrientationBuilder(
      builder: (context, orientation) {
        return orientation == Orientation.landscape
            ? _buildWide(context, indexStack, content)
            : _buildNarrow(context, indexStack, content);
      },
    );
  }

  Widget _buildNarrow(BuildContext context, Widget indexStack, Widget content) {
    final colorScheme = Theme.of(context).colorScheme;
    return Stack(
      children: [
        Obx(
          () => Scaffold(
            backgroundColor: colorScheme.surface,
            body: indexStack,
            bottomNavigationBar: NavigationBar(
              selectedIndex: controller.index.value,
              onDestinationSelected: controller.setIndex,
              backgroundColor: colorScheme.surfaceContainer,
              indicatorColor: colorScheme.secondaryContainer,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Remix.bear_smile_line),
                  selectedIcon: Icon(Remix.bear_smile_fill),
                  label: "漫画",
                ),
                NavigationDestination(
                  icon: Icon(Remix.article_line),
                  selectedIcon: Icon(Remix.article_fill),
                  label: "资讯",
                ),
                NavigationDestination(
                  icon: Icon(Remix.book_open_line),
                  selectedIcon: Icon(Remix.book_open_fill),
                  label: "轻小说",
                ),
                NavigationDestination(
                  icon: Icon(Remix.heart_line),
                  selectedIcon: Icon(Remix.heart_fill),
                  label: "我的订阅",
                ),
                NavigationDestination(
                  icon: Icon(Remix.user_smile_line),
                  selectedIcon: Icon(Remix.user_smile_fill),
                  label: "我的",
                ),
              ],
            ),
          ),
        ),
        Obx(
          () => IgnorePointer(
            ignoring: !controller.showContent.value,
            child: content,
          ),
        )
      ],
    );
  }

  Widget _buildWide(BuildContext context, Widget indexStack, Widget content) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLow,
      body: Row(
        children: [
          Obx(
            () => NavigationRail(
              backgroundColor: colorScheme.surfaceContainerLow,
              labelType: NavigationRailLabelType.all,
              useIndicator: true,
              indicatorColor: colorScheme.secondaryContainer,
              onDestinationSelected: controller.setIndex,
              selectedIndex: controller.index.value,
              leading: Padding(
                padding: EdgeInsets.only(
                  top: AppStyle.statusBarHeight + 8,
                  bottom: 12,
                ),
                child: M3EContainer(
                  Shapes.c9SidedCookie,
                  width: 44,
                  height: 44,
                  color: colorScheme.primaryContainer,
                  child: Icon(
                    Remix.book_2_fill,
                    color: colorScheme.onPrimaryContainer,
                    size: 20,
                  ),
                ),
              ),
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Remix.bear_smile_line),
                  selectedIcon: Icon(Remix.bear_smile_fill),
                  label: Text("漫画"),
                ),
                NavigationRailDestination(
                  icon: Icon(Remix.article_line),
                  selectedIcon: Icon(Remix.article_fill),
                  label: Text("资讯"),
                ),
                NavigationRailDestination(
                  icon: Icon(Remix.book_open_line),
                  selectedIcon: Icon(Remix.book_open_fill),
                  label: Text("轻小说"),
                ),
                NavigationRailDestination(
                  icon: Icon(Remix.heart_line),
                  selectedIcon: Icon(Remix.heart_fill),
                  label: Text("我的订阅"),
                ),
                NavigationRailDestination(
                  icon: Icon(Remix.user_smile_line),
                  selectedIcon: Icon(Remix.user_smile_fill),
                  label: Text("我的"),
                ),
              ],
            ),
          ),
          Container(
            width: 450,
            decoration: BoxDecoration(
              color: colorScheme.surface,
              border: Border(
                right: BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.35),
                ),
              ),
            ),
            child: indexStack,
          ),
          Expanded(
            child: Container(
              color: colorScheme.surfaceContainerLowest,
              child: content,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIndexStack() {
    return Obx(
      () => AnimatedIndexedStack(
        key: controller.indexKey,
        index: controller.index.value,
        duration: AppSettingsService.instance.eInkMode.value
            ? Duration.zero
            : const Duration(milliseconds: 220),
        children: controller.pages,
      ),
    );
  }

  /// 子路由
  Widget _buildContentNavigator() {
    /// 仅当子路由存在且顶层无模态页/抽屉时由子路由消费返回；其余情况放行系统级返回
    return Obx(
      () => PopScope(
        canPop: !controller.showContent.value ||
            AppNavigator.hasRootOverlay ||
            AppNavigator.hasOpenDrawer,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop &&
              AppNavigator.subNavigatorKey?.currentState?.canPop() == true) {
            AppNavigator.subNavigatorKey!.currentState!.pop();
          }
        },
        child: ClipRect(
          child: Navigator(
            key: AppNavigator.subNavigatorKey,
            initialRoute: '/',
            onUnknownRoute: (settings) => M3EGetPageRoute(
              page: () => const EmptyPage(),
            ),
            observers: [
              SubNavigatorObserver(),
            ],
            onGenerateRoute: AppPages.generateSubRoute,
          ),
        ),
      ),
    );
  }
}

/// 子路由监听
class SubNavigatorObserver extends NavigatorObserver {
  @override
  void didPush(Route route, Route? previousRoute) {
    super.didPush(route, previousRoute);
    if (previousRoute != null) {
      var routeName = route.settings.name ?? "";
      AppNavigator.currentContentRouteName = routeName;
      Get.find<IndexController>().showContent.value = routeName != '/';
    }
  }

  @override
  void didPop(Route route, Route? previousRoute) {
    super.didPop(route, previousRoute);

    var routeName = previousRoute?.settings.name ?? "";
    AppNavigator.currentContentRouteName = routeName;
    Get.find<IndexController>().showContent.value = routeName != '/';
  }
}
