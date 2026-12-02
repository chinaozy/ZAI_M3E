import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/services/app_settings_service.dart';
import 'package:zai_m3e/services/deep_link_service.dart';
import 'package:zai_m3e/app/dialog_utils.dart';
import 'package:zai_m3e/app/event_bus.dart';
import 'package:zai_m3e/app/utils.dart';
import 'package:zai_m3e/modules/comic/home/comic_home_page.dart';
import 'package:zai_m3e/modules/news/home/news_home_controller.dart';
import 'package:zai_m3e/modules/news/home/news_home_page.dart';
import 'package:zai_m3e/modules/novel/home/novel_home_controller.dart';
import 'package:zai_m3e/modules/novel/home/novel_home_page.dart';
import 'package:zai_m3e/modules/user/subscribe/user_subscribe_controller.dart';
import 'package:zai_m3e/modules/user/subscribe/user_subscribe_pgae.dart';
import 'package:zai_m3e/modules/user/user_home_page.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:get/get.dart';
import 'package:multi_split_view/multi_split_view.dart';

class IndexController extends GetxController {
  final index = 0.obs;
  final showContent = false.obs;
  final GlobalKey indexKey = GlobalKey();
  final GlobalKey subRouterKey = GlobalKey();

  final MultiSplitViewController multiSplitViewController =
      MultiSplitViewController(areas: [
    Area(min: 400, size: 500),
  ]);

  static const String kRootSubscribeTag = 'root_subscribe';

  final List<Widget> pages = [
    const ComicHomePage(),
    const SizedBox(),
    const SizedBox(),
    const SizedBox(),
    const UserHomePage(),
  ];
  @override
  void onInit() {
    DeepLinkService.instance.init();
    Future.delayed(Duration.zero, showFirstRun);
    super.onInit();
  }

  @override
  void onReady() {
    super.onReady();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      DeepLinkService.instance.consumePendingLink();
    });
  }

  @override
  void onClose() {}

  void setIndex(int i, {int subscribeType = 0}) {
    if (i == 1 && pages[i] is SizedBox) {
      Get.put(NewsHomeController());
      pages[i] = const NewsHomePage();
    } else if (i == 2 && pages[i] is SizedBox) {
      Get.put(NovelHomeController());
      pages[i] = const NovelHomePage();
    } else if (i == 3 && pages[i] is SizedBox) {
      pages[i] = UserSubscribePage(
        type: subscribeType,
        isRootTab: true,
        controllerTag: kRootSubscribeTag,
      );
    }
    if (index.value == i) {
      EventBus.instance.emit<int>(EventBus.kBottomNavigationBarClicked, i);
    }
    index.value = i;
  }

  /// 切换到“我的订阅”首页标签并定位到漫画(0)或小说(1)子标签
  void openSubscribeTab({int type = 0}) {
    final targetType = type.clamp(0, 1).toInt();
    final subState = AppNavigator.subNavigatorKey?.currentState;
    if (subState != null && subState.canPop()) {
      subState.popUntil((route) => route.isFirst);
    }
    setIndex(3, subscribeType: targetType);
    if (Get.isRegistered<UserSubscribeController>(tag: kRootSubscribeTag)) {
      final subController =
          Get.find<UserSubscribeController>(tag: kRootSubscribeTag);
      if (subController.tabController.index != targetType) {
        subController.tabController.animateTo(targetType);
      }
    }
  }

  void showFirstRun() async {
    if (AppSettingsService.instance.firstRun) {
      AppSettingsService.instance.setNoFirstRun();
      DialogUtils.showStatement();
      Utils.checkUpdate();
    } else {
      Utils.checkUpdate();
    }
  }
}
