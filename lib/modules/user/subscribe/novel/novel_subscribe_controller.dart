import 'package:zai_m3e/app/app_constant.dart';
import 'package:zai_m3e/app/controller/base_controller.dart';
import 'package:zai_m3e/models/user/subscribe_novel_model.dart';
import 'package:zai_m3e/requests/user_request.dart';
import 'package:zai_m3e/services/user_service.dart';
import 'package:get/get.dart';

class NovelSubscribeController
    extends BasePageController<UserSubscribeNovelModel> {
  NovelSubscribeController() {
    for (var item in List.generate(
        26, (index) => String.fromCharCode(index + 65).toLowerCase())) {
      letters.addAll({item: "${item.toUpperCase()}开头"});
    }
  }
  final UserRequest request = UserRequest();

  var letter = "".obs;

  Map letters = {
    "": "全部",
    "number": "数字开头",
  };

  Map<int, String> types = {
    0: "全部订阅",
    2: "已读",
    1: "未读",
  };
  var type = 0.obs;

  @override
  Future<List<UserSubscribeNovelModel>> getData(int page, int pageSize) async {
    var ls = await request.novelSubscribes(
      subType: type.value,
      letter: letter.value,
      page: page,
    );
    if (page > 1) {
      final existingIds = list.map((e) => e.id).toSet();
      ls = ls.where((e) => !existingIds.contains(e.id)).toList();
    }
    UserService.instance.subscribedNovelIds.addAll(ls.map((e) => e.id));
    return ls;
  }

  var editMode = false.obs;
  void cancelEdit() {
    for (var item in list) {
      item.isChecked.value = false;
    }
    editMode.value = false;
  }

  void cancelSub() async {
    var ids = list.where((x) => x.isChecked.value).map((e) => e.id).toList();
    if (ids.isEmpty) {
      cancelEdit();
      return;
    }
    cancelEdit();
    await UserService.instance.cancelSubscribe(ids, AppConstant.kTypeNovel);
    easyRefreshController.callRefresh();
  }
}
