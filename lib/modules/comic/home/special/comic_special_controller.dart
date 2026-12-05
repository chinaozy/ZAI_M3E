import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/controller/base_controller.dart';
import 'package:zai_m3e/models/comic/special_model.dart';
import 'package:zai_m3e/requests/comic_request.dart';
import 'package:zai_m3e/routes/app_navigator.dart';

class ComicSpecialController extends GetxController
    with GetTickerProviderStateMixin {
  final List<ComicSpecialCategory> categories = ComicSpecialCategory.values;
  late final TabController tabController;

  @override
  void onInit() {
    tabController = TabController(length: categories.length, vsync: this);
    super.onInit();
  }

  void scrollToTopOrRefresh() {
    final activeCategory = categories[tabController.index];
    if (Get.isRegistered<ComicSpecialListController>(
        tag: activeCategory.name)) {
      Get.find<ComicSpecialListController>(tag: activeCategory.name)
          .scrollToTopOrRefresh();
    }
  }

  @override
  void onClose() {
    tabController.dispose();
    super.onClose();
  }
}

class ComicSpecialListController extends BasePageController<ComicSpecialModel> {
  final ComicSpecialCategory category;
  final ComicRequest request = ComicRequest();

  ComicSpecialListController(this.category) {
    pageSize = 12;
  }

  bool _pcHasMore = true;
  bool _h5HasMore = true;
  int _pcLoaded = 0;
  int _h5Loaded = 0;
  Map<String, int>? _h5TitleToId;

  void _resetPaginationState() {
    _pcHasMore = true;
    _h5HasMore = true;
    _pcLoaded = 0;
    _h5Loaded = 0;
    _h5TitleToId = null;
  }

  Future<Map<String, int>> _loadH5TitleToId() async {
    const h5BatchSize = 100;
    const maxPages = 5;
    final allH5 = <ComicSpecialModel>[];
    var h5Page = 1;
    while (h5Page <= maxPages) {
      final res = await request.specialH5List(page: h5Page, size: h5BatchSize);
      allH5.addAll(res.items);
      if (res.items.isEmpty || allH5.length >= res.total) {
        break;
      }
      h5Page++;
    }
    return buildH5TitleIdMap(allH5);
  }

  @override
  Future<List<ComicSpecialModel>> getData(int page, int pageSize) async {
    if (page == 1) {
      _resetPaginationState();
    }

    switch (category) {
      case ComicSpecialCategory.hot:
        if (!_h5HasMore) {
          return <ComicSpecialModel>[];
        }
        final res = await request.specialH5List(page: page, size: pageSize);
        _h5Loaded += res.items.length;
        _h5HasMore = res.items.isNotEmpty && _h5Loaded < res.total;
        return res.items;
      case ComicSpecialCategory.monthly:
        if (!_pcHasMore) {
          return <ComicSpecialModel>[];
        }
        late final ComicSpecialPageResult pcRes;
        if (page == 1 || _h5TitleToId == null) {
          final results = await Future.wait<dynamic>(<Future<dynamic>>[
            request.specialPcList(
              page: page,
              size: pageSize,
              cate: category.pcCate,
            ),
            _loadH5TitleToId(),
          ]);
          pcRes = results[0] as ComicSpecialPageResult;
          _h5TitleToId = results[1] as Map<String, int>;
        } else {
          pcRes = await request.specialPcList(
            page: page,
            size: pageSize,
            cate: category.pcCate,
          );
        }
        _pcLoaded += pcRes.items.length;
        _pcHasMore = pcRes.items.isNotEmpty && _pcLoaded < pcRes.total;
        return resolveMonthlySpecialItems(
          pcItems: pcRes.items,
          h5TitleToId: _h5TitleToId ?? const <String, int>{},
        );
      case ComicSpecialCategory.isekai:
        if (!_pcHasMore) {
          return <ComicSpecialModel>[];
        }
        final res = await request.specialPcList(
          page: page,
          size: pageSize,
          cate: category.pcCate,
        );
        _pcLoaded += res.items.length;
        _pcHasMore = res.items.isNotEmpty && _pcLoaded < res.total;
        return res.items;
      case ComicSpecialCategory.other:
        if (page > 1 && !_pcHasMore) {
          return <ComicSpecialModel>[];
        }
        final res = await request.specialPcList(
          page: page,
          size: pageSize,
          cate: category.pcCate,
        );
        _pcLoaded += res.items.length;
        _pcHasMore = res.items.isNotEmpty && _pcLoaded < res.total;
        final items = List<ComicSpecialModel>.from(res.items);
        if (page == 1) {
          final existingTitles =
              items.map((e) => e.title.trim().toLowerCase()).toSet();
          final existingUrls =
              items.map((e) => e.resolvedWebUrl.trim()).toSet();
          for (final staticItem in kOtherStaticSpecialItems) {
            final normalizedTitle = staticItem.title.trim().toLowerCase();
            final url = staticItem.resolvedWebUrl.trim();
            if (!existingTitles.contains(normalizedTitle) &&
                !existingUrls.contains(url)) {
              items.add(staticItem);
            }
          }
        }
        return items;
    }
  }

  void toDetail(ComicSpecialModel item) {
    if (item.openInApp) {
      AppNavigator.toSpecialDetail(item.id);
    } else {
      AppNavigator.toWebView(item.resolvedWebUrl);
    }
  }
}
