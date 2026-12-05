import 'dart:async';

import 'package:zai_m3e/app/event_bus.dart';
import 'package:zai_m3e/models/comic/detail_info.dart';
import 'package:zai_m3e/models/db/comic_history.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/services/comic_download_service.dart';
import 'package:zai_m3e/services/db_service.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';

class ComicDownloadedDetailController extends GetxController {
  final ComicDownloadedItem info;
  late final RxList<ComicDetailVolume> volumes;
  ComicDownloadedDetailController(this.info) {
    volumes = RxList<ComicDetailVolume>.from(info.volumes);
  }

  /// 阅读记录
  Rx<ComicHistory?> history = Rx<ComicHistory?>(null);

  /// 更新漫画记录
  StreamSubscription<dynamic>? updateComicSubscription;

  /// 编辑模式
  var editMode = false.obs;

  /// 展开简介
  var expandDescription = false.obs;

  RxSet<ComicDetailChapterItem> selectItems = RxSet<ComicDetailChapterItem>();

  @override
  void onInit() {
    updateComicSubscription = EventBus.instance.listen(
      EventBus.kUpdatedComicHistory,
      (id) {
        if (id == info.comicId) {
          getHistory();
        }
      },
    );

    getHistory();

    super.onInit();
  }

  @override
  void onClose() {
    updateComicSubscription?.cancel();
    super.onClose();
  }

  void getHistory() {
    var comicHistory = DBService.instance.getComicHistory(info.comicId);
    if (comicHistory != null) {
      history.value = comicHistory;
      history.update((val) {});
    }
  }

  /// 开始/继续阅读
  void read() {
    if (volumes.isEmpty) {
      SmartDialog.showToast("没有可阅读的章节");
      return;
    }
    if (volumes.first.chapters.isEmpty) {
      SmartDialog.showToast("没有可阅读的章节");
      return;
    }
    //查找记录
    if (history.value != null && history.value!.chapterId != 0) {
      ComicDetailVolume? volume;
      ComicDetailChapterItem? chapter;
      for (var volumeItem in volumes) {
        var chapterItem = volumeItem.chapters.firstWhereOrNull(
          (x) => x.chapterId == history.value!.chapterId,
        );
        if (chapterItem != null) {
          volume = volumeItem;
          chapter = chapterItem;
          break;
        }
      }
      if (volume != null && chapter != null) {
        var chapters = List<ComicDetailChapterItem>.from(volume.chapters);
        //正序
        chapters.sort((a, b) => a.chapterOrder.compareTo(b.chapterOrder));
        AppNavigator.toComicReader(
          comicId: info.comicId,
          comicTitle: info.comicName,
          comicCover: info.comicCover,
          chapters: chapters,
          chapter: chapter,
          isLongComic: info.isLongComic,
        );
      } else {
        SmartDialog.showToast("未找到历史记录对应章节，将从头开始阅读");
        readStart();
      }
    } else {
      readStart();
    }
  }

  void readStart() {
    //从头开始
    var volume = volumes.first;
    var chapters = List<ComicDetailChapterItem>.from(volume.chapters);
    //正序
    chapters.sort((a, b) => a.chapterOrder.compareTo(b.chapterOrder));
    var chapter = chapters.first;
    AppNavigator.toComicReader(
      comicId: info.comicId,
      comicCover: info.comicCover,
      comicTitle: info.comicName,
      chapters: chapters,
      chapter: chapter,
      isLongComic: info.isLongComic,
    );
  }

  void readChapter(ComicDetailVolume volume, ComicDetailChapterItem item) {
    var chapters = List<ComicDetailChapterItem>.from(volume.chapters);
    //正序
    chapters.sort((a, b) => a.chapterOrder.compareTo(b.chapterOrder));
    AppNavigator.toComicReader(
      comicId: info.comicId,
      comicCover: info.comicCover,
      comicTitle: info.comicName,
      chapters: chapters,
      chapter: item,
      isLongComic: info.isLongComic,
    );
  }

  void toDetail() {
    AppNavigator.toComicDetail(info.comicId);
  }

  void toAddDownload() {
    AppNavigator.toComicDownloadSelect(info.comicId);
  }

  void setEditMode() {
    selectItems.clear();
    editMode.value = true;
  }

  void enterEditModeWithChapter(ComicDetailChapterItem item) {
    selectItems.clear();
    selectItems.add(item);
    editMode.value = true;
  }

  void exitEditMode() {
    selectItems.clear();
    editMode.value = false;
  }

  int get totalChapterCount =>
      volumes.fold(0, (sum, v) => sum + v.chapters.length);

  bool get isAllSelected =>
      totalChapterCount > 0 && selectItems.length >= totalChapterCount;

  void selectAll() {
    if (isAllSelected) {
      selectItems.clear();
      return;
    }
    for (var volume in volumes) {
      selectItems.addAll(volume.chapters);
    }
  }

  void delete() {
    if (selectItems.isEmpty) {
      SmartDialog.showToast("请先选择要删除的章节");
      return;
    }
    final targets = selectItems.toList();
    final targetIds = targets.map((e) => e.chapterId).toSet();
    for (var item in targets) {
      ComicDownloadService.instance.deleteChapter(info.comicId, item.chapterId);
    }
    for (var volume in volumes) {
      volume.chapters.removeWhere((c) => targetIds.contains(c.chapterId));
    }
    volumes.removeWhere((v) => v.chapters.isEmpty);
    volumes.refresh();
    exitEditMode();
    SmartDialog.showToast("删除成功");
    if (volumes.isEmpty) {
      AppNavigator.closePage();
    }
  }

  void selectItem(ComicDetailChapterItem item) {
    if (selectItems.contains(item)) {
      selectItems.remove(item);
    } else {
      selectItems.add(item);
    }
  }
}
