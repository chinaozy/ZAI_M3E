import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/controller/base_controller.dart';
import 'package:zai_m3e/app/event_bus.dart';
import 'package:zai_m3e/modules/comic/home/category/comic_category_controller.dart';
//import 'package:zai_m3e/modules/comic/home/category/comic_category_controller.dart';
import 'package:zai_m3e/modules/comic/home/latest/comic_latest_controller.dart';
import 'package:zai_m3e/modules/comic/home/rank/comic_rank_controller.dart';
import 'package:zai_m3e/modules/comic/home/recommend/comic_recommend_controller.dart';
import 'package:zai_m3e/modules/comic/home/special/comic_special_controller.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:get/get.dart';

class ComicHomeController extends GetxController
    with GetTickerProviderStateMixin {
  late TabController tabController;

  StreamSubscription<dynamic>? streamSubscription;

  @override
  void onInit() {
    streamSubscription = EventBus.instance.listen(
      EventBus.kBottomNavigationBarClicked,
      (index) {
        if (index == 0) {
          refreshOrScrollTop();
        }
      },
    );
    tabController = TabController(length: 5, vsync: this);

    super.onInit();
  }

  void refreshOrScrollTop() {
    var tabIndex = tabController.index;
    BasePageController? controller;
    if (tabIndex == 0) {
      controller = Get.find<ComicRecommendController>();
    } else if (tabIndex == 1) {
      controller = Get.find<ComicLatestController>();
    } else if (tabIndex == 2) {
      controller = Get.find<ComicCategoryController>();
    } else if (tabIndex == 3) {
      controller = Get.find<ComicRankController>();
    } else if (tabIndex == 4) {
      if (Get.isRegistered<ComicSpecialController>()) {
        Get.find<ComicSpecialController>().scrollToTopOrRefresh();
      }
      return;
    }
    controller?.scrollToTopOrRefresh();
  }

  void search() {
    AppNavigator.toComicSearch();
  }
}
