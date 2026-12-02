import 'package:zai_m3e/app/controller/base_controller.dart';
import 'package:zai_m3e/models/news/news_banner_model.dart';
import 'package:zai_m3e/models/news/news_list_item_model.dart';
import 'package:zai_m3e/models/news/news_tag_model.dart';
import 'package:zai_m3e/requests/news_request.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';

class NewsListController extends BasePageController<NewsListItemModel> {
  final NewsRequest request = NewsRequest();
  final NewsTagModel tag;
  NewsListController(this.tag);

  RxList<NewsBannerModel> banners = RxList<NewsBannerModel>();

  @override
  Future<List<NewsListItemModel>> getData(int page, int pageSize) async {
    if (tag.id == 0 && page == 1) {
      loadBanner();
    }
    return await request.getNewsList(tag.id, page);
  }

  void loadBanner() async {
    try {
      banners.value = await request.banner();
    } catch (e) {
      SmartDialog.showToast(e.toString());
    }
  }

  void openBanner(NewsBannerModel item) {
    AppNavigator.toNewsDetail(
      url: item.objectUrl ?? "",
      newsId: item.objectId ?? 0,
      title: item.title,
    );
  }
}
