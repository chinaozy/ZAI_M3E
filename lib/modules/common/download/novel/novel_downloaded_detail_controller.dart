import 'dart:async';

import 'package:zai_m3e/app/event_bus.dart';

import 'package:zai_m3e/models/db/novel_history.dart';
import 'package:zai_m3e/models/novel/novel_detail_model.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/services/novel_download_service.dart';
import 'package:zai_m3e/services/db_service.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';

class NovelDownloadedDetailController extends GetxController {
  final NovelDownloadedItem info;
  late final RxList<NovelDetailVolume> volumes;
  NovelDownloadedDetailController(this.info) {
    volumes = RxList<NovelDetailVolume>.from(info.volumes);
  }

  /// 阅读记录
  Rx<NovelHistory?> history = Rx<NovelHistory?>(null);

  /// 更新漫画记录
  StreamSubscription<dynamic>? updateNovelSubscription;

  /// 编辑模式
  var editMode = false.obs;

  /// 展开简介
  var expandDescription = false.obs;

  RxSet<NovelDetailChapter> selectItems = RxSet<NovelDetailChapter>();

  @override
  void onInit() {
    updateNovelSubscription = EventBus.instance.listen(
      EventBus.kUpdatedNovelHistory,
      (id) {
        if (id == info.novelId) {
          getHistory();
        }
      },
    );

    getHistory();

    super.onInit();
  }

  @override
  void onClose() {
    updateNovelSubscription?.cancel();
    super.onClose();
  }

  void getHistory() {
    var novelHistory = DBService.instance.getNovelHistory(info.novelId);
    if (novelHistory != null) {
      history.value = novelHistory;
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
      NovelDetailChapter? chapter;
      for (var volumeItem in volumes) {
        var chapterItem = volumeItem.chapters.firstWhereOrNull(
          (x) => x.chapterId == history.value!.chapterId,
        );
        if (chapterItem != null) {
          chapter = chapterItem;
          break;
        }
      }

      if (chapter != null) {
        List<NovelDetailChapter> chapters = [];
        for (var volume in volumes) {
          chapters.addAll(volume.chapters);
        }

        AppNavigator.toNovelReader(
          novelId: info.novelId,
          novelCover: info.novelCover,
          novelTitle: info.novelName,
          chapter: chapter,
          chapters: chapters,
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
    List<NovelDetailChapter> chapters = [];
    for (var volume in volumes) {
      chapters.addAll(volume.chapters);
    }
    var chapter = chapters.first;
    AppNavigator.toNovelReader(
      novelId: info.novelId,
      novelCover: info.novelCover,
      novelTitle: info.novelName,
      chapter: chapter,
      chapters: chapters,
    );
  }

  void readChapter(NovelDetailVolume volume, NovelDetailChapter item) {
    List<NovelDetailChapter> chapters = [];
    for (var volume in volumes) {
      chapters.addAll(volume.chapters);
    }

    AppNavigator.toNovelReader(
      novelId: info.novelId,
      novelCover: info.novelCover,
      novelTitle: info.novelName,
      chapters: chapters,
      chapter: item,
    );
  }

  void toDetail() {
    AppNavigator.toNovelDetail(info.novelId);
  }

  void toAddDownload() {
    AppNavigator.toNovelDownloadSelect(info.novelId);
  }

  void setEditMode() {
    selectItems.clear();
    editMode.value = true;
  }

  void enterEditModeWithChapter(NovelDetailChapter item) {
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

  bool isVolumeAllSelected(NovelDetailVolume volume) =>
      volume.chapters.isNotEmpty &&
      volume.chapters.every((c) => selectItems.contains(c));

  bool isVolumePartiallySelected(NovelDetailVolume volume) =>
      !isVolumeAllSelected(volume) &&
      volume.chapters.any((c) => selectItems.contains(c));

  void toggleVolume(NovelDetailVolume volume) {
    if (isVolumeAllSelected(volume)) {
      selectItems.removeAll(volume.chapters);
    } else {
      selectItems.addAll(volume.chapters);
    }
  }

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
    final targetKeys = targets.map((e) => "${e.volumeId}_${e.chapterId}").toSet();
    for (var item in targets) {
      NovelDownloadService.instance
          .deleteChapter(info.novelId, item.volumeId, item.chapterId);
    }
    final updatedVolumes = <NovelDetailVolume>[];
    for (final v in volumes) {
      final remaining = v.chapters
          .where((c) => !targetKeys.contains("${c.volumeId}_${c.chapterId}"))
          .toList();
      if (remaining.isNotEmpty) {
        updatedVolumes.add(
          NovelDetailVolume(
            volumeId: v.volumeId,
            volumeName: v.volumeName,
            volumeOrder: v.volumeOrder,
            chapters: remaining,
          ),
        );
      }
    }
    volumes.assignAll(updatedVolumes);
    exitEditMode();
    SmartDialog.showToast("删除成功");
    if (volumes.isEmpty) {
      AppNavigator.closePage();
    }
  }

  void selectItem(NovelDetailChapter item) {
    if (selectItems.contains(item)) {
      selectItems.remove(item);
    } else {
      selectItems.add(item);
    }
  }
}
