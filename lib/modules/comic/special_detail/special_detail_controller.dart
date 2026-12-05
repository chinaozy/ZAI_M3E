import 'package:zai_m3e/app/app_constant.dart';
import 'package:zai_m3e/app/controller/base_controller.dart';
import 'package:zai_m3e/app/utils.dart';
import 'package:zai_m3e/models/comic/special_detail_model.dart';
import 'package:zai_m3e/requests/comic_request.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/services/user_service.dart';
import 'package:get/get.dart';

class SpecialDetailController extends BaseController {
  final int id;
  SpecialDetailController(this.id);

  final ComicRequest request = ComicRequest();

  Rx<ComicSpecialDetailModel?> detail = Rx<ComicSpecialDetailModel?>(null);

  @override
  void onInit() {
    loadData();
    super.onInit();
  }

  void loadData() async {
    try {
      pageLoadding.value = true;
      pageError.value = false;
      var result = await request.specialDetail(id: id);
      detail.value = result;
    } catch (e) {
      handleError(e, showPageError: true);
    } finally {
      pageLoadding.value = false;
    }
  }

  void subscribeAll() {
    if (detail.value == null) {
      return;
    }
    UserService.instance.addSubscribe(
      detail.value!.comics.map((e) => e.id).toList(),
      AppConstant.kTypeComic,
    );
  }

  void share() {
    if (detail.value == null) {
      return;
    }
    final url = detail.value!.pageUrl.startsWith('http')
        ? detail.value!.pageUrl
        : 'https://zt.zaimanhua.com/details?id=$id';
    Utils.share(
      url,
      content: detail.value?.title ?? "",
    );
  }

  void comment() {
    if (detail.value == null) {
      return;
    }
    AppNavigator.toComment(objId: id, type: AppConstant.kTypeSpecial);
  }
}
