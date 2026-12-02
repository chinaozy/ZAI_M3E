import 'dart:async';

import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/controller/base_controller.dart';
import 'package:zai_m3e/app/event_bus.dart';
import 'package:zai_m3e/modules/user/subscribe/comic/comic_subscribe_controller.dart';
import 'package:zai_m3e/modules/user/subscribe/novel/novel_subscribe_controller.dart';
import 'package:zai_m3e/services/user_service.dart';

class UserSubscribeController extends GetxController
    with GetSingleTickerProviderStateMixin {
  final int type;
  final bool isRootTab;

  UserSubscribeController(
    this.type, {
    this.isRootTab = false,
  });

  late TabController tabController;
  StreamSubscription<dynamic>? streamSubscription;

  @override
  void onInit() {
    tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: type.clamp(0, 1).toInt(),
    );
    if (isRootTab) {
      streamSubscription = EventBus.instance.listen(
        EventBus.kBottomNavigationBarClicked,
        (index) {
          if (index == 3 && UserService.instance.logined.value) {
            refreshOrScrollTop();
          }
        },
      );
    }
    super.onInit();
  }

  void refreshOrScrollTop() {
    BasePageController? controller;
    if (tabController.index == 0 &&
        Get.isRegistered<ComicSubscribeController>()) {
      controller = Get.find<ComicSubscribeController>();
    } else if (tabController.index == 1 &&
        Get.isRegistered<NovelSubscribeController>()) {
      controller = Get.find<NovelSubscribeController>();
    }
    if (controller == null) return;
    if (controller.scrollController.hasClients) {
      controller.scrollToTopOrRefresh();
    } else {
      controller.refreshData();
    }
  }

  @override
  void onClose() {
    streamSubscription?.cancel();
    tabController.dispose();
    super.onClose();
  }
}
