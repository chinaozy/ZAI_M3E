import 'package:zai_m3e/app/controller/base_controller.dart';
import 'package:zai_m3e/models/novel/category_model.dart';
import 'package:zai_m3e/requests/novel_request.dart';
import 'package:zai_m3e/routes/app_navigator.dart';

class NovelCategoryController extends BasePageController<NovelCategoryModel> {
  final NovelRequest request = NovelRequest();

  @override
  Future<List<NovelCategoryModel>> getData(int page, int pageSize) async {
    if (page > 1) {
      return [];
    }
    var ls = await request.categores();

    return ls;
  }

  void toDetail(NovelCategoryModel item) {
    AppNavigator.toNovelCategoryDetail(item.tagId);
  }
}
