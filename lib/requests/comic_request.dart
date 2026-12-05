import 'dart:convert';

import 'package:get/get.dart';
import 'package:zai_m3e/app/app_error.dart';
import 'package:zai_m3e/app/log.dart';
import 'package:zai_m3e/models/comic/author_model.dart';
import 'package:zai_m3e/models/comic/category_comic_model.dart';
import 'package:zai_m3e/models/comic/category_filter_model.dart';
import 'package:zai_m3e/models/comic/category_item_model.dart';
import 'package:zai_m3e/models/comic/chapter_detail_model.dart';
import 'package:zai_m3e/models/comic/chapter_detail_web_model.dart';
import 'package:zai_m3e/models/comic/chapter_info.dart';
import 'package:zai_m3e/models/comic/comic_related_model.dart';
import 'package:zai_m3e/models/comic/detail_info.dart';
import 'package:zai_m3e/models/comic/detail_model.dart';
import 'package:zai_m3e/models/comic/detail_v1_model.dart';
import 'package:zai_m3e/models/comic/rank_item_model.dart';
import 'package:zai_m3e/models/comic/recommend_model.dart';
import 'package:zai_m3e/models/comic/search_item.dart';
import 'package:zai_m3e/models/comic/search_model.dart';
import 'package:zai_m3e/models/comic/special_model.dart';
import 'package:zai_m3e/models/comic/update_item_model.dart';
import 'package:zai_m3e/models/comic/view_point_model.dart';
import 'package:zai_m3e/models/comic/web_search_model.dart';
import 'package:zai_m3e/models/db/download_status.dart';
import 'package:zai_m3e/requests/common/api.dart';
import 'package:zai_m3e/requests/common/http_client.dart';
import 'package:zai_m3e/services/comic_download_service.dart';
import 'package:zai_m3e/services/user_service.dart';
import 'package:zai_m3e/services/zmh_search_index_service.dart';

import '../models/comic/special_detail_model.dart';

class ComicRequest {
  /// 漫画-推荐
  Future<List<ComicRecommendModel>> recommend() async {
    var list = <ComicRecommendModel>[];
    var result = await HttpClient.instance.getJson('/comic/recommend/index');

    for (var item in result) {
      list.add(ComicRecommendModel.fromJson(item));
    }
    return list;
  }

  /// 猜你喜欢
  Future<List<ComicRecommendItemModel>> refreshRecommend(int categoryId,
      {int page = 1, int size = 3}) async {
    var result = await HttpClient.instance.getJson(
      '/comic/recommend/more',
      queryParameters: {"cateId": categoryId, "size": size, "page": page},
    );
    List<ComicRecommendItemModel> list = [];

    for (var item in result["data"]["recommendList"]) {
      list.add(ComicRecommendItemModel.fromJson(item));
    }
    return list;
  }

  /// 首页-我的订阅
  Future<ComicRecommendModel> recommendSubscribe() async {
    var result = await HttpClient.instance.getJson(
      '/comic/sub/list',
      needLogin: true,
      checkCode: true,
      queryParameters: {"status": 0, "firstLetter": "", "page": 1, "size": 3},
    );

    var list = <ComicRecommendItemModel>[];
    for (var item in result["subList"]) {
      list.add(ComicRecommendItemModel.fromJson(item));
    }
    return ComicRecommendModel(
      categoryId: 49,
      title: "我的订阅",
      sort: 0,
      data: list,
    );
  }

  /// 最近更新
  Future<List<ComicUpdateItemModel>> latest(
      {required int type, int page = 1}) async {
    var result = await HttpClient.instance.getJson(
      '/comic/update/list/$type/$page',
      needLogin: true,
    );
    var list = <ComicUpdateItemModel>[];
    for (var item in result["data"]) {
      list.add(ComicUpdateItemModel.fromJson(item));
    }
    return list;
  }

  /// 分类
  Future<List<ComicCategoryItemModel>> categores() async {
    var list = <ComicCategoryItemModel>[];
    var result = await HttpClient.instance.getJson(
      '/comic/filter/category',
      queryParameters: {"source": 1},
      checkCode: true,
    );
    for (var item in result["cateList"]) {
      list.add(ComicCategoryItemModel.fromJson(item));
    }
    return list;
  }

  /// 补全官方 /comic/filter/category 未下发但实际可用的漫画分类标签
  static const List<({int tagId, String tagName})>
      supplementalComicCategoryTags = [
    (tagId: 16, tagName: "其他"),
    (tagId: 8, tagName: "爱情"),
    (tagId: 4, tagName: "冒险"),
    (tagId: 5, tagName: "欢乐向"),
    (tagId: 3243, tagName: "ゆり"),
    (tagId: 13, tagName: "校园"),
    (tagId: 7, tagName: "科幻"),
    (tagId: 5077, tagName: "东方"),
    (tagId: 5848, tagName: "奇幻"),
    (tagId: 7568, tagName: "搞笑"),
    (tagId: 3242, tagName: "亲情"),
    (tagId: 6, tagName: "格斗"),
    (tagId: 3246, tagName: "纯爱"),
    (tagId: 11, tagName: "魔法"),
    (tagId: 3254, tagName: "治愈"),
    (tagId: 6316, tagName: "轻小说"),
    (tagId: 3245, tagName: "悬疑"),
    (tagId: 12, tagName: "神鬼"),
    (tagId: 3328, tagName: "职场"),
    (tagId: 3248, tagName: "热血"),
    (tagId: 3252, tagName: "萌系"),
    (tagId: 17, tagName: "四格"),
    (tagId: 14, tagName: "惊悚"),
    (tagId: 10, tagName: "竞技"),
    (tagId: 13627, tagName: "舰娘"),
    (tagId: 5806, tagName: "魔幻"),
    (tagId: 3244, tagName: "秀吉"),
    (tagId: 3255, tagName: "励志"),
    (tagId: 3250, tagName: "历史"),
    (tagId: 3326, tagName: "音乐舞蹈"),
    (tagId: 3251, tagName: "战争"),
    (tagId: 9, tagName: "侦探"),
    (tagId: 3327, tagName: "美食"),
    (tagId: 6219, tagName: "节操"),
    (tagId: 30788, tagName: "日常"),
    (tagId: 4518, tagName: "TS"),
    (tagId: 4459, tagName: "高清单行"),
    (tagId: 18522, tagName: "AA"),
    (tagId: 3325, tagName: "机战"),
    (tagId: 3249, tagName: "泛爱"),
    (tagId: 3365, tagName: "西方魔幻"),
    (tagId: 23323, tagName: "福瑞"),
    (tagId: 3253, tagName: "宅系"),
    (tagId: 3324, tagName: "武侠"),
    (tagId: 23388, tagName: "生存"),
    (tagId: 31137, tagName: "画集"),
    (tagId: 7900, tagName: "仙侠"),
    (tagId: 6437, tagName: "颜艺"),
    (tagId: 34093, tagName: "2025冬"),
    (tagId: 36172, tagName: "2026春"),
    (tagId: 17192, tagName: "动画"),
  ];

  /// 合并「全部漫画」、接口标签与补全标签（按 tagId 去重）
  static List<ComicCategoryFilterItemModel> mergeCategoryFilterItems(
    List<ComicCategoryFilterItemModel> apiItems, {
    Iterable<({int tagId, String tagName})> extraTags = const [],
  }) {
    final seenIds = <int>{0};
    final merged = <ComicCategoryFilterItemModel>[
      ComicCategoryFilterItemModel(tagId: 0, tagName: "全部漫画"),
    ];

    void addItem(int tagId, String tagName) {
      if (tagId == 0 || tagName.isEmpty || !seenIds.add(tagId)) {
        return;
      }
      merged.add(ComicCategoryFilterItemModel(tagId: tagId, tagName: tagName));
    }

    for (final item in apiItems) {
      addItem(item.tagId, item.tagName);
    }
    for (final item in supplementalComicCategoryTags) {
      addItem(item.tagId, item.tagName);
    }
    for (final item in extraTags) {
      addItem(item.tagId, item.tagName);
    }
    return merged;
  }

  /// 分类-筛选
  Future<List<ComicCategoryFilterModel>> categoryFilter() async {
    var result = await HttpClient.instance.getJson(
      '/comic/filter/category',
      queryParameters: {"source": 1},
      checkCode: true,
    );
    var list = <ComicCategoryFilterItemModel>[];
    for (var item in result["cateList"]) {
      list.add(ComicCategoryFilterItemModel.fromJson(item));
    }
    final dynamicIndexTags = Get.isRegistered<ZmhSearchIndexService>()
        ? ZmhSearchIndexService.instance.tags
            .map((e) => (tagId: e.tagId, tagName: e.name))
        : const <({int tagId, String tagName})>[];
    return [
      ComicCategoryFilterModel(
        title: "全部分类",
        items: mergeCategoryFilterItems(list, extraTags: dynamicIndexTags),
      ),
    ];
  }

  /// 分类下漫画
  /// - [ids] 标签
  /// - [sort] 排序,0=人气,1=更新
  /// - [page] 页数，从0开始
  Future<List<ComicCategoryComicModel>> categoryComic({
    required int id,
    int sort = 1,
    int page = 1,
    int status = 0,
  }) async {
    var list = <ComicCategoryComicModel>[];
    var result = await HttpClient.instance.getJson('/comic/filter/list',
        queryParameters: {
          "theme": id,
          "status": status,
          "sortType": sort,
          "page": page,
          "size": 20,
        },
        checkCode: true,
        needLogin: true // 登录可以更多内容
        );
    for (var item in result["comicList"]) {
      list.add(ComicCategoryComicModel.fromJson(item));
    }
    return list;
  }

  /// 排行榜
  Future<List<ComicRankListItemModel>> rank({
    required int tagId,
    required byTime,
    required rankType,
    int page = 1,
  }) async {
    var result = await HttpClient.instance.getJson('/comic/rank/list',
        queryParameters: {
          'tag_id': tagId,
          'by_time': byTime,
          'rank_type': rankType,
          'page': page
        },
        needLogin: true // 登录可以更多内容
        );
    var list = <ComicRankListItemModel>[];
    for (var item in result["data"] ?? []) {
      list.add(ComicRankListItemModel.fromJson(item));
    }
    return list;
  }

  /// 排行榜-分类
  Future<Map<int, String>> rankFilter() async {
    // var result = await HttpClient.instance.getJson(
    //   '/comic/filter/category',
    //   queryParameters: {"source": 1},
    //   checkCode: true,
    // );
    Map<int, String> map = {0: "全部分类"};
    return map;
  }

  /// 专题（移动端 H5 列表）
  Future<ComicSpecialPageResult> specialH5List({
    int page = 1,
    int size = 12,
  }) async {
    final result = await HttpClient.instance.getJson(
      '/zt/h5/list',
      baseUrl: Api.BASE_URL_API_V1,
      queryParameters: {
        'page': page,
        'size': size,
      },
      headers: const {'Platform': 'h5'},
      withDefaultParameter: false,
      checkCode: true,
    );
    final data = result is Map ? Map<String, dynamic>.from(result) : <String, dynamic>{};
    final rawList = data['subjectList'];
    final items = <ComicSpecialModel>[];
    if (rawList is List) {
      for (final item in rawList) {
        if (item is Map) {
          items.add(
            ComicSpecialModel.fromH5Json(Map<String, dynamic>.from(item)),
          );
        }
      }
    }
    final total = data['total'] is int ? data['total'] as int : items.length;
    return ComicSpecialPageResult(items: items, total: total);
  }

  /// 专题（桌面端 PC 列表）
  Future<ComicSpecialPageResult> specialPcList({
    int page = 1,
    int size = 12,
    int cate = 0,
  }) async {
    final result = await HttpClient.instance.getJson(
      '/zt/pc/list',
      baseUrl: Api.BASE_URL_API_V1,
      queryParameters: {
        'page': page,
        'size': size,
        'cate': cate,
      },
      withDefaultParameter: false,
      checkCode: true,
    );
    final data = result is Map ? Map<String, dynamic>.from(result) : <String, dynamic>{};
    final rawList = data['list'];
    final items = <ComicSpecialModel>[];
    if (rawList is List) {
      for (final item in rawList) {
        if (item is Map) {
          items.add(
            ComicSpecialModel.fromPcJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }
    final total = data['total'] is int ? data['total'] as int : items.length;
    return ComicSpecialPageResult(items: items, total: total);
  }

  /// 专题详情
  Future<ComicSpecialDetailModel> specialDetail({required int id}) async {
    var result = await HttpClient.instance.getJson(
      '/zt/h5/detail',
      baseUrl: Api.BASE_URL_API_V1,
      queryParameters: {'id': id},
      withDefaultParameter: false,
      checkCode: true,
    );

    return ComicSpecialDetailModel.fromJson(
      Map<String, dynamic>.from(result as Map),
    );
  }

  /// 作者详情
  /// - [page] 页数，从1开始
  Future<ComicAuthorModel> authorDetail({required int id, int page = 1}) async {
    var result = await HttpClient.instance.getJson(
      '/comic/list_by_author',
      queryParameters: {
        'tag_id': id,
        'page': page
      },
      needLogin: true,
    );

    return ComicAuthorModel.fromJson(result);
  }

  /// 作品相关
  Future<ComicRelatedModel> related({required int id}) async {
    var result = await HttpClient.instance.getJson(
      '/v3/comic/related/$id.json',
    );

    return ComicRelatedModel.fromJson(result);
  }

  Future<ComicDetailInfo> comicDetail(
      {required int comicId, bool priorityV1 = false}) async {
    ComicDetailInfo? v4Info;
    var errorMsg = "";
    try {
      if (priorityV1) {
        return ComicDetailInfo.fromV1(await comicDetailV1(comicId: comicId),
            isHide: true);
      } else {
        v4Info = ComicDetailInfo.fromV4(await comicDetailV4(comicId: comicId));
        if (v4Info.volumes.any((v) => v.chapters.isNotEmpty)) {
          return v4Info;
        }
      }
    } catch (e) {
      errorMsg += "${priorityV1 ? "V1" : "V4"}：$e";
    }

    if (!priorityV1) {
      try {
        final webInfo = await comicDetailWebComic2(comicId: comicId);
        if (webInfo.volumes.any((v) => v.chapters.isNotEmpty) || v4Info == null) {
          return webInfo;
        }
      } catch (e) {
        errorMsg += "\nWebComic2：$e";
      }
      if (v4Info != null) {
        return v4Info;
      }
    }

    try {
      if (priorityV1) {
        return ComicDetailInfo.fromV4(await comicDetailV4(comicId: comicId));
      } else {
        return ComicDetailInfo.fromV1(await comicDetailV1(comicId: comicId),
            isHide: errorMsg.contains("漫画不存在"));
      }
    } catch (e) {
      errorMsg += "\n${priorityV1 ? "V4" : "V1"}：$e";
      throw AppError("ComicID:$comicId\n无法读取漫画信息，可能需要登录或有等级限制\n$errorMsg");
    }
  }

  /// 漫画详情 - 网页端 comic2 接口（部分隐藏漫画仅网页端返回完整章节）
  Future<ComicDetailInfo> comicDetailWebComic2({
    required int comicId,
  }) async {
    final query = <String, dynamic>{
      'channel': 'pc',
      'app_name': 'zmh',
      'version': '1.0.0',
      'timestamp': DateTime.now().millisecondsSinceEpoch.toString(),
      'id': comicId,
    };
    if (UserService.instance.logined.value) {
      query['uid'] = UserService.instance.userId;
    }
    var result = await HttpClient.instance.getJson(
      '/api/v1/comic2/comic/detail',
      baseUrl: Api.BASE_URL_WEB_MANHUA,
      queryParameters: query,
      headers: {
        'Platform': 'pc',
        'Referer': 'https://manhua.zaimanhua.com/details/$comicId',
      },
      withDefaultParameter: false,
      needLogin: true,
      checkCode: true,
    );
    if (result is Map && result['comicInfo'] is Map) {
      return ComicDetailInfo.fromWebComic2(
        Map<String, dynamic>.from(result['comicInfo'] as Map),
      );
    }
    throw AppError("无法读取网页端漫画详情");
  }

  /// 漫画详情
  Future<ComicDetailModel> comicDetailV4({
    required int comicId,
  }) async {
    var result = await HttpClient.instance.getJson(
      '/comic/detail/$comicId',
      needLogin: true,
      checkCode: true,
    );

    return ComicDetailModel.fromJson(result);
  }

  /// 漫画详情
  Future<ComicDetailV1Model> comicDetailV1({
    required int comicId,
  }) async {
    var result = await HttpClient.instance.getJson(
      '/dynamic/comicinfo/$comicId.json',
      baseUrl: "https://api.dmzj.com",
      needLogin: true,
    );
    var data = json.decode(result);
    if (data["result"] != 1) {
      throw AppError(data["msg"]);
    }
    if (data["data"]?["info"]?["id"] == null) {
      throw AppError("无法读取漫画信息");
    }
    return ComicDetailV1Model.fromJson(data["data"]);
  }

  /// 漫画搜索
  /// - [page] 页数从0开始
  /// - [keyword] 关键字
  Future<List<SearchComicItem>> search(
      {required String keyword, int page = 1}) async {
    var list = <ComicSearchModel>[];
    var result = await HttpClient.instance.getJson(
      '/search/index',
      queryParameters: {
        "keyword": keyword,
        "page": page,
        "size": 20,
      },
      checkCode: true,
    );
    for (var item in result["list"]) {
      list.add(ComicSearchModel.fromJson(item));
    }
    return list.map((e) => SearchComicItem.fromApi(e)).toList();
  }

  /// 漫画搜索热词
  Future<Map<int, String>> searchHotWord() async {
    var result = await HttpClient.instance.getJson(
      '/search/hot/0.json',
    );
    Map<int, String> map = {};
    for (var item in result) {
      map.addAll({
        item["id"]: item["name"],
      });
    }
    return map;
  }

  /// 章节详情
  Future<ComicChapterDetail> chapterDetail(
      {required int comicId,
      required int chapterId,
      required bool useHD}) async {
    //查询本地是否存在
    var localInfo =
        ComicDownloadService.instance.box.get("${comicId}_$chapterId");
    if (localInfo != null && localInfo.status == DownloadStatus.complete) {
      return ComicChapterDetail.fromDownload(localInfo);
    }

    try {
      var v4 = await chapterDetailV4(comicId: comicId, chapterId: chapterId);
      final info = ComicChapterDetail.fromV4(v4, useHD);
      if (info.pageUrls.isNotEmpty) {
        return info;
      }
    } catch (e) {
      Log.logPrint(e);
    }

    try {
      return await chapterDetailWebComic2(
        comicId: comicId,
        chapterId: chapterId,
        useHD: useHD,
      );
    } catch (e) {
      Log.logPrint(e);
    }

    try {
      var v1 = await chapterDetailWeb(comicId: comicId, chapterId: chapterId);
      return ComicChapterDetail.fromWebApi(v1);
    } catch (e) {
      Log.logPrint(e);
      throw AppError("ComicID:$comicId ChapterID:$chapterId\n无法读取章节信息");
    }
  }

  /// 章节详情 - 网页端 comic2 接口
  Future<ComicChapterDetail> chapterDetailWebComic2({
    required int comicId,
    required int chapterId,
    required bool useHD,
  }) async {
    final query = <String, dynamic>{
      'channel': 'pc',
      'app_name': 'zmh',
      'version': '1.0.0',
      'timestamp': DateTime.now().millisecondsSinceEpoch.toString(),
      'comic_id': comicId,
      'chapter_id': chapterId,
    };
    if (UserService.instance.logined.value) {
      query['uid'] = UserService.instance.userId;
    }
    var result = await HttpClient.instance.getJson(
      '/api/v1/comic2/chapter/detail',
      baseUrl: Api.BASE_URL_WEB_MANHUA,
      queryParameters: query,
      headers: {
        'Platform': 'pc',
        'Referer': 'https://manhua.zaimanhua.com/details/$comicId',
      },
      withDefaultParameter: false,
      needLogin: true,
      checkCode: true,
    );
    if (result is Map && result['chapterInfo'] is Map) {
      final info = ComicChapterDetail.fromWebComic2(
        Map<String, dynamic>.from(result['chapterInfo'] as Map),
        useHD,
      );
      if (info.pageUrls.isNotEmpty) {
        return info;
      }
    }
    throw AppError("无法读取章节图片");
  }

  /// 章节详情-V4
  Future<ComicChapterDetailModel> chapterDetailV4(
      {required int comicId, required int chapterId}) async {
    var result = await HttpClient.instance.getJson(
      '/comic/chapter/$comicId/$chapterId',
      needLogin: true,
      checkCode: true,
    );

    var data = ComicChapterDetailModel.fromJson(result["data"]);

    return data;
  }

  /// 章节详情-WebAPI
  Future<ComicChapterDetailWebModel> chapterDetailWeb(
      {required int comicId, required int chapterId}) async {
    var result = await HttpClient.instance.getJson(
      '/chapinfo/$comicId/$chapterId.html',
      baseUrl: "https://m.idmzj.com",
      needLogin: true,
    );
    if (result.toString().startsWith("{")) {
      var data = json.decode(result);
      return ComicChapterDetailWebModel.fromJson(data);
    } else {
      throw AppError(result);
    }
  }

  /// 观点、吐槽
  Future<List<ComicViewPointModel>> viewPoints(
      {required int comicId, required int chapterId}) async {
    var list = <ComicViewPointModel>[];
    var result = await HttpClient.instance.getJson('/viewpoint/list',
        needLogin: true,
        checkCode: true,
        queryParameters: {
          "type": 0,
          "comicId": comicId,
          "chapterId": chapterId
        });
    var resList = result['list'] ?? [];
    for (var item in resList) {
      list.add(ComicViewPointModel.fromJson(item));
    }
    return list;
  }

  /// 点赞观点、吐槽
  Future<bool> likeViewPoint({required int comicId, required int id}) async {
    await HttpClient.instance.postJson(
      '/viewpoint/praise',
      checkCode: true,
      data: {
        "sub_type": comicId,
        "uid": UserService.instance.userId,
        "vote_id": id,
      },
    );
    return true;
  }

  /// 点赞观点、吐槽
  Future<bool> sendViewPoint(
      {required int comicId,
      required int chapterId,
      required String content,
      required int page}) async {
    await HttpClient.instance.postJson(
      '/viewpoint/add',
      checkCode: true,
      needLogin: true,
      data: {
        "comicId": comicId,
        "page": page,
        "type": 0,
        "chapterId": chapterId,
        "content": content,
      },
    );
    return true;
  }

  /// 漫画搜索-Web接口
  /// - [keyword] 关键字
  Future<List<SearchComicItem>> searchWeb({required String keyword}) async {
    var list = <ComicWebSearchModel>[];
    var result = await HttpClient.instance.getText(
      'http://sacg.idmzj.com/comicsum/search.php',
      baseUrl: "",
      queryParameters: {
        "s": keyword,
      },
    );
    var data = jsonDecode(result.substring(20, result.lastIndexOf(';')));
    for (var item in data) {
      list.add(ComicWebSearchModel.fromJson(item));
    }
    return list.map((e) => SearchComicItem.fromWeb(e)).toList();
  }

  /// 根据漫画拼音标识解析漫画ID
  Future<int?> resolveComicIdByPy(String comicPy) async {
    var result = await HttpClient.instance.getJson(
      '/api/v1/comic1/comic/detail',
      baseUrl: 'https://www.zaimanhua.com',
      queryParameters: {
        'comic_py': comicPy,
      },
      needLogin: true,
      checkCode: true,
    );
    if (result is Map) {
      final dynamic rawId = result['comicInfo']?['id'] ?? result['id'];
      final id = int.tryParse(rawId?.toString() ?? '');
      if (id != null && id > 0) {
        return id;
      }
    }
    return null;
  }
}
