import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/dialog_utils.dart';
import 'package:zai_m3e/app/controller/base_controller.dart';
import 'package:zai_m3e/app/log.dart';
import 'package:zai_m3e/models/comic/search_item.dart';
import 'package:zai_m3e/requests/comic_request.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/services/local_storage_service.dart';
import 'package:get/get.dart';

class ComicSearchController extends BasePageController<SearchComicItem> {
  final String keyword;
  ComicSearchController(this.keyword) {
    searchController = TextEditingController(text: keyword);
    showHotWord.value = keyword.isEmpty;
  }
  late TextEditingController searchController;
  final ComicRequest request = ComicRequest();

  String _keyword = "";

  RxMap<int, String> hotWords = <int, String>{}.obs;
  RxList<String> searchHistory = <String>[].obs;

  var showHotWord = true.obs;

  @override
  void onInit() {
    _loadHistory();
    if (keyword.isNotEmpty) {
      submit();
    }
    super.onInit();
  }

  void _loadHistory() {
    final raw = LocalStorageService.instance.getValue<List<dynamic>>(
      LocalStorageService.kComicSearchHistory,
      const [],
    );
    searchHistory.assignAll(
      raw.map((e) => e.toString()).where((e) => e.isNotEmpty),
    );
  }

  void _saveHistory() {
    LocalStorageService.instance.setValue(
      LocalStorageService.kComicSearchHistory,
      searchHistory.toList(),
    );
  }

  void addHistory(String keyword) {
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) return;
    searchHistory.remove(trimmed);
    searchHistory.insert(0, trimmed);
    if (searchHistory.length > 20) {
      searchHistory.removeRange(20, searchHistory.length);
    }
    _saveHistory();
  }

  void removeHistory(String keyword) {
    searchHistory.remove(keyword);
    _saveHistory();
  }

  Future<void> clearHistory() async {
    if (searchHistory.isEmpty) return;
    final confirmed = await DialogUtils.showAlertDialog(
      "确定要清空所有最近搜索记录吗？",
      title: "清空搜索记录",
    );
    if (confirmed) {
      searchHistory.clear();
      _saveHistory();
    }
  }

  void searchByHistory(String keyword) {
    searchController.text = keyword;
    searchController.selection = TextSelection.collapsed(
      offset: keyword.length,
    );
    submit();
  }

  void clearInput() {
    searchController.clear();
    list.clear();
    pageEmpty.value = false;
    pageError.value = false;
    showHotWord.value = true;
  }

  void submit() async {
    final text = searchController.text.trim();
    if (text.isEmpty) {
      clearInput();
      return;
    }

    if (int.tryParse(text) != null && await numberJumpComic()) {
      addHistory(text);
      return;
    }

    if (text.startsWith("id:\\") && await handelJumpComic()) {
      addHistory(text);
      return;
    }

    showHotWord.value = false;
    _keyword = text;
    addHistory(_keyword);
    refreshData();
  }

  Future<bool> handelJumpComic() async {
    var id = int.tryParse(searchController.text.replaceAll("id:\\", "")) ?? 0;
    if (id != 0) {
      AppNavigator.toComicDetail(id);
      return true;
    } else {
      return false;
    }
  }

  Future numberJumpComic() async {
    if (!await DialogUtils.showAlertDialog(
      "你输入了纯数字，是否跳转至对应的漫画?",
      title: "漫画ID跳转",
    )) {
      return false;
    }
    return await handelJumpComic();
  }

  @override
  Future<List<SearchComicItem>> getData(int page, int pageSize) async {
    if (searchController.text.isEmpty) {
      return [];
    }
    // if (AppSettingsService.instance.comicSearchUseWebApi.value) {
    //   //WEB接口不能分页
    //   if (page > 1) {
    //     return [];
    //   }
    //   return await request.searchWeb(keyword: _keyword);
    // } else {
    return await request.search(keyword: _keyword, page: page);
    //}
  }

  void loadHotWord() async {
    try {
      hotWords.value = await request.searchHotWord();
    } catch (e) {
      Log.logPrint(e);
    }
  }
}
