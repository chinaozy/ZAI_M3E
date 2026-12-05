import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/dialog_utils.dart';
import 'package:zai_m3e/app/controller/base_controller.dart';
import 'package:zai_m3e/app/log.dart';
import 'package:zai_m3e/models/comic/search_item.dart';
import 'package:zai_m3e/requests/comic_request.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/services/app_settings_service.dart';
import 'package:zai_m3e/services/local_storage_service.dart';
import 'package:zai_m3e/services/zmh_search_index_service.dart';
import 'package:get/get.dart';

class ComicSearchController extends BasePageController<SearchComicItem> {
  final String keyword;
  ComicSearchController(this.keyword) {
    searchController = TextEditingController(text: keyword);
    showHotWord.value = keyword.isEmpty;
  }
  late TextEditingController searchController;
  final ComicRequest request = ComicRequest();
  final AppSettingsService settings = AppSettingsService.instance;
  final ZmhSearchIndexService indexService = ZmhSearchIndexService.instance;

  String _keyword = "";

  RxMap<int, String> hotWords = <int, String>{}.obs;
  RxList<String> searchHistory = <String>[].obs;
  RxSet<int> selectedTagBits = <int>{}.obs;
  RxString sortMode = 'relevance'.obs;

  var showHotWord = true.obs;
  StreamSubscription<bool>? _advSubscription;

  @override
  void onInit() {
    _loadHistory();
    _advSubscription = settings.comicAdvancedSearch.listen((enabled) {
      if (enabled) {
        unawaited(indexService.ensureLoaded().catchError((e) {
          Log.logPrint(e);
        }));
      }
      if (!showHotWord.value) {
        if (_keyword.isEmpty && selectedTagBits.isEmpty) {
          clearInput();
        } else {
          refreshData();
        }
      }
    });
    if (settings.comicAdvancedSearch.value) {
      unawaited(indexService.ensureLoaded().catchError((e) {
        Log.logPrint(e);
      }));
    }
    if (keyword.isNotEmpty) {
      submit();
    }
    super.onInit();
  }

  @override
  void onClose() {
    _advSubscription?.cancel();
    searchController.dispose();
    super.onClose();
  }

  void toggleAdvancedSearch(bool value) {
    settings.setComicAdvancedSearch(value);
  }

  void setSortMode(String mode) {
    if (sortMode.value == mode) return;
    sortMode.value = mode;
    if (settings.comicAdvancedSearch.value && !showHotWord.value) {
      refreshData();
    }
  }

  void retryLoadIndex() {
    unawaited(indexService.ensureLoaded(forceRefresh: true).catchError((e) {
      Log.logPrint(e);
    }));
  }

  void toggleTag(int bit) {
    if (selectedTagBits.contains(bit)) {
      selectedTagBits.remove(bit);
    } else {
      selectedTagBits.add(bit);
    }
    if (!settings.comicAdvancedSearch.value) {
      return;
    }
    _keyword = searchController.text.trim();
    if (_keyword.isEmpty && selectedTagBits.isEmpty) {
      clearInput();
    } else {
      showHotWord.value = false;
      refreshData();
    }
  }

  void clearTags() {
    if (selectedTagBits.isEmpty) return;
    selectedTagBits.clear();
    _keyword = searchController.text.trim();
    if (_keyword.isEmpty) {
      clearInput();
    } else if (!showHotWord.value) {
      refreshData();
    }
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
    _keyword = "";
    if (settings.comicAdvancedSearch.value && selectedTagBits.isNotEmpty) {
      showHotWord.value = false;
      refreshData();
      return;
    }
    list.clear();
    pageEmpty.value = false;
    pageError.value = false;
    showHotWord.value = true;
  }

  void submit() async {
    final text = searchController.text.trim();
    if (text.isEmpty) {
      if (settings.comicAdvancedSearch.value && selectedTagBits.isNotEmpty) {
        _keyword = "";
        showHotWord.value = false;
        refreshData();
        return;
      }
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
    if (settings.comicAdvancedSearch.value) {
      if (_keyword.isEmpty && selectedTagBits.isEmpty) {
        return [];
      }
      return await indexService.search(
        keyword: _keyword,
        selectedTagBits: selectedTagBits.toSet(),
        page: page,
        pageSize: pageSize,
        sort: sortMode.value,
      );
    }
    if (_keyword.isEmpty) {
      return [];
    }
    return await request.search(keyword: _keyword, page: page);
  }

  void loadHotWord() async {
    try {
      hotWords.value = await request.searchHotWord();
    } catch (e) {
      Log.logPrint(e);
    }
  }
}
