import 'dart:async';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher_string.dart';
import 'package:zai_m3e/app/controller/base_controller.dart';
import 'package:zai_m3e/app/log.dart';
import 'package:zai_m3e/models/novel/recommend_model.dart';
import 'package:zai_m3e/modules/index/index_controller.dart';
import 'package:zai_m3e/modules/novel/home/novel_home_controller.dart';
import 'package:zai_m3e/requests/novel_request.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/services/user_service.dart';

class NovelRecommendController extends BasePageController<NovelRecommendModel> {
  final NovelRequest request = NovelRequest();
  StreamSubscription<dynamic>? subLogin;
  StreamSubscription<dynamic>? subLogout;

  @override
  void onInit() {
    subLogin = UserService.loginedStream.listen((event) {
      loadSubscribe();
    });
    subLogout = UserService.logoutStream.listen((event) {
      list.removeWhere((x) => x.categoryId == 49);
    });
    super.onInit();
  }

  @override
  Future<List<NovelRecommendModel>> getData(int page, int pageSize) async {
    var ls = await request.recommend();
    if (UserService.instance.logined.value) {
      loadSubscribe();
    }
    return ls;
  }

  /// 加载我的订阅
  void loadSubscribe() async {
    try {
      var result = await request.recommendSubscribe();
      var index = list.indexWhere((x) => x.categoryId == 49);
      if (result.data.isEmpty) {
        if (index != -1) {
          list.removeAt(index);
        }
        return;
      }
      if (index != -1) {
        list[index] = result;
      } else {
        list.insert(list.isNotEmpty ? 1 : 0, result);
      }
    } catch (e) {
      Log.logPrint(e);
    }
  }

  void openDetail(NovelRecommendItemModel item) {
    //漫画=1
    if (item.type == null || item.type == 2) {
      AppNavigator.toNovelDetail(
        item.objId ?? item.id ?? 0,
      );
    } else if (item.type == 1) {
      //专题=5
      AppNavigator.toComicDetail(
        item.objId ?? 0,
      );
    } else if (item.type == 5) {
      //专题=5
      AppNavigator.toSpecialDetail(
        item.objId ?? 0,
      );
    } else if (item.type == 6) {
      //网页=6
      AppNavigator.toWebView(item.url ?? "");
    } else if (item.type == 7) {
      //新闻=7
      AppNavigator.toNewsDetail(
        url: item.url ?? "",
        newsId: item.objId ?? 0,
        title: item.title,
      );
    } else if (item.type == 8) {
      //作者=8
      AppNavigator.toComicAuthorDetail(item.objId ?? 0);
    } else if (item.type == 13) {
      //社区=13
      //直接跳转至网页
      launchUrlString(
          "http://m.forum.idmzj.com/thread/detail?tid=${item.objId}");
    } else {
      SmartDialog.showToast("未知类型，无法跳转");
    }
  }

  void toLatest() {
    var homeController = Get.find<NovelHomeController>();
    homeController.tabController.animateTo(1);
  }

  void toMySubscribe() {
    if (Get.isRegistered<IndexController>()) {
      Get.find<IndexController>().openSubscribeTab(type: 1);
    } else {
      AppNavigator.toUserSubscribe(type: 1);
    }
  }

  @override
  void onClose() {
    subLogin?.cancel();
    subLogout?.cancel();
    super.onClose();
  }
}
