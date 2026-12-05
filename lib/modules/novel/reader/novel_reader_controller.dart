import 'dart:async';
import 'dart:io';

import 'package:battery_plus/battery_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:html_unescape/html_unescape.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:zai_m3e/app/app_color.dart';
import 'package:zai_m3e/app/app_constant.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/controller/base_controller.dart';
import 'package:zai_m3e/app/dialog_utils.dart';
import 'package:zai_m3e/app/log.dart';
import 'package:zai_m3e/models/db/download_status.dart';
import 'package:zai_m3e/models/db/novel_download_info.dart';
import 'package:zai_m3e/models/novel/novel_detail_model.dart';
import 'package:zai_m3e/requests/novel_request.dart';
import 'package:zai_m3e/services/app_settings_service.dart';
import 'package:zai_m3e/services/db_service.dart';
import 'package:zai_m3e/widgets/predictive_back_widgets.dart';
import 'package:zai_m3e/services/novel_download_service.dart';
import 'package:zai_m3e/services/novel_font_service.dart';
import 'package:zai_m3e/services/reader_system_ui_service.dart';
import 'package:zai_m3e/services/reader_volume_key_service.dart';
import 'package:zai_m3e/services/user_service.dart';

// ignore: depend_on_referenced_packages
import 'package:path/path.dart' as p;

class NovelReaderController extends BaseController {
  final int novelId;
  final String novelTitle;
  final String novelCover;
  final List<NovelDetailChapter> chapters;
  final FocusNode focusNode = FocusNode();
  NovelDetailChapter chapter;
  NovelReaderController({
    required this.novelId,
    required this.novelTitle,
    required this.novelCover,
    required this.chapters,
    required this.chapter,
  }) {
    chapterIndex.value = chapters.indexOf(chapter);
  }

  /// 当前章节索引
  var chapterIndex = 0.obs;

  /// 当前页面
  var currentIndex = 0.obs;

  /// 最大页面
  var maxPage = 0.obs;

  /// 阅读进度，百分比
  var progress = 0.0.obs;

  final AppSettingsService settings = AppSettingsService.instance;
  final NovelRequest request = NovelRequest();

  final PageController pageController = PageController();
  final ScrollController scrollController = ScrollController();

  /// 连接信息监听
  StreamSubscription<List<ConnectivityResult>>? connectivitySubscription;

  /// 电量信息监听
  StreamSubscription<BatteryState>? batterySubscription;

  /// 时钟定时器
  Timer? _clockTimer;

  /// 连接类型
  Rx<ConnectivityResult> connectivityType =
      Rx<ConnectivityResult>(ConnectivityResult.other);

  /// 电量信息
  Rx<int> batteryLevel = 0.obs;

  /// 显示电量
  RxBool showBattery = true.obs;

  /// 当前时间（HH:mm）
  RxString currentTime = "".obs;

  /// 文本内容
  var content = "".obs;

  /// 是否是图片
  var isPicture = false.obs;

  /// 是否为本地缓存
  var isLocal = false;

  /// 图片列表
  RxList<String> pictures = RxList<String>();

  var contentLength = 0;
  int _restoreIndex = 0;

  /// 是否显示控制器
  var showControls = false.obs;

  /// 阅读方向
  var direction = 0.obs;

  /// 左手模式
  bool get leftHandMode => settings.novelReaderLeftHandMode.value;

  /// 翻页动画
  bool get pageAnimation => settings.novelReaderPageAnimation.value;

  @override
  void onInit() {
    initConnectivity();
    initBattery();
    initClock();
    direction.value = settings.novelReaderDirection.value;

    scrollController.addListener(listenVertical);
    if (settings.novelReaderFullScreen.value) {
      setFull();
    } else {
      exitFull();
    }
    ReaderVolumeKeyService.instance.start(
      enabled: settings.novelReaderVolumeKeyTurnPage.value,
      onVolumeUp: forwardPage,
      onVolumeDown: nextPage,
    );

    loadContent();
    super.onInit();
  }

  /// 初始化电池信息
  void initBattery() async {
    try {
      //没有电池的Mac似乎会闪退,暂时屏蔽Mac
      //https://github.com/xiaoyaocz/zai_x/discussions/146
      if (Platform.isMacOS) {
        showBattery.value = false;
        return;
      }
      var battery = Battery();
      batterySubscription =
          battery.onBatteryStateChanged.listen((BatteryState state) async {
        try {
          var level = await battery.batteryLevel;
          batteryLevel.value = level;
          showBattery.value = true;
        } catch (e) {
          showBattery.value = false;
        }
      });
      batteryLevel.value = await battery.batteryLevel;
      showBattery.value = true;
    } catch (e) {
      showBattery.value = false;
    }
  }

  /// 初始化时钟
  void initClock() {
    _updateClock();
    _clockTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _updateClock(),
    );
  }

  void _updateClock() {
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    currentTime.value = '$hh:$mm';
  }

  /// 初始化连接状态
  void initConnectivity() async {
    var connectivity = Connectivity();
    connectivitySubscription =
        connectivity.onConnectivityChanged.listen((results) {
      final result = _pickConnectivityType(results);
      //提醒
      if (connectivityType.value != result &&
          result == ConnectivityResult.mobile) {
        SmartDialog.showToast("您已切换至数据网络，请注意流量消耗");
      }
      connectivityType.value = result;
    });
    connectivityType.value =
        _pickConnectivityType(await connectivity.checkConnectivity());
  }

  ConnectivityResult _pickConnectivityType(List<ConnectivityResult> results) {
    for (final result in results) {
      if (result != ConnectivityResult.none) {
        return result;
      }
    }
    return ConnectivityResult.none;
  }

  /// 监听竖向模式时滚动百分比
  void listenVertical() {
    if (scrollController.position.maxScrollExtent > 0) {
      progress.value = scrollController.position.pixels /
          scrollController.position.maxScrollExtent;
    }
  }

  @override
  void onClose() {
    scrollController.removeListener(listenVertical);
    _clockTimer?.cancel();
    connectivitySubscription?.cancel();
    batterySubscription?.cancel();
    ReaderVolumeKeyService.instance.stop();
    exitFull();
    uploadHistory();
    super.onClose();
  }

  /// 加载内容
  Future loadContent() async {
    try {
      pageLoadding.value = true;
      pageError.value = false;
      content.value = "";
      currentIndex.value = 0;
      isLocal = false;
      chapter = chapters[chapterIndex.value];
      _restoreIndex = _historyIndexForCurrentChapter();

      //查询本地是否存在
      var localInfo = NovelDownloadService.instance.box
          .get("${novelId}_${chapter.volumeId}_${chapter.chapterId}");
      if (localInfo != null && localInfo.status == DownloadStatus.complete) {
        return await loadFromLocal(localInfo);
      }

      var text = await request.novelContent(
        volumeId: chapter.volumeId,
        chapterId: chapter.chapterId,
      );

      contentLength = text.length;

      var subStr = text.substring(0, text.length < 200 ? text.length : 200);
      //检查是否是插画
      if (subStr.contains(RegExp('<img.*?>'))) {
        List<String> imgs = [];
        for (var item
            in RegExp(r'<img.*?src=[' '""](.*?)[' '""].*?>').allMatches(text)) {
          var src = item.group(1);
          if (src != null && src.isNotEmpty) {
            imgs.add(src);
          }
        }
        isPicture.value = true;

        pictures.value = imgs;

        content.value = text;
        maxPage.value = pictures.length;

        SmartDialog.showToast("双击插画可放大、保存哦~");
      } else {
        isPicture.value = false;

        text = HtmlUnescape().convert(text);
        text = text
            .replaceAll('\r\n', '\n')
            .replaceAll("<br/>", "\n")
            .replaceAll('<br />', "\n")
            .replaceAll('\n\n\n', "\n")
            .replaceAll('\n\n', "\n")
            .replaceAll('\n', "\n　　")
            .replaceAll(RegExp(r"　　\s+"), "　　");

        content.value = text;
      }
      if (scrollController.hasClients) {
        scrollController.jumpTo(0);
        progress.value = 0.0;
      }
      preloadContent();
      //TODO 阅读记录跳转
      //上传记录
      restoreHistoryPosition();
    } catch (e) {
      pageError.value = true;
      errorMsg.value = e.toString();
    } finally {
      pageLoadding.value = false;
    }

    //SmartDialog.dismiss(status: SmartStatus.loading);
  }

  Future loadFromLocal(NovelDownloadInfo local) async {
    try {
      isLocal = true;
      var file = File(p.join(NovelDownloadService.instance.savePath,
          local.taskId, local.fileName));

      var text = await file.readAsString();

      //检查是否是插画
      if (local.isImage) {
        List<String> imgs = local.imageFiles
            .map((e) =>
                p.join(NovelDownloadService.instance.savePath, local.taskId, e))
            .toList();

        isPicture.value = true;

        pictures.value = imgs;

        content.value = text;
        maxPage.value = pictures.length;

        SmartDialog.showToast("双击插画可放大、保存哦~");
      } else {
        isPicture.value = false;

        text = HtmlUnescape().convert(text);
        text = text
            .replaceAll('\r\n', '\n')
            .replaceAll("<br/>", "\n")
            .replaceAll('<br />', "\n")
            .replaceAll('\n\n\n', "\n")
            .replaceAll('\n\n', "\n")
            .replaceAll('\n', "\n　　")
            .replaceAll(RegExp(r"　　\s+"), "　　");

        content.value = text;
      }
      if (scrollController.hasClients) {
        scrollController.jumpTo(0);
        progress.value = 0.0;
      }
      preloadContent();
      //TODO 阅读记录跳转
      //上传记录
      restoreHistoryPosition();
    } catch (e) {
      pageError.value = true;
      errorMsg.value = e.toString();
    } finally {
      pageLoadding.value = false;
    }
  }

  /// 预加载下一话
  void preloadContent() async {
    try {
      if (chapterIndex.value == chapters.length - 1) {
        return;
      }
      var nextChapter = chapters[chapterIndex.value + 1];
      await request.novelContent(
        volumeId: nextChapter.volumeId,
        chapterId: nextChapter.chapterId,
      );
    } catch (e) {
      Log.logPrint(e);
    }
  }

  /// 上传历史记录
  void uploadHistory() {
    var chapter = chapters[chapterIndex.value];
    var ratio = currentProgressRatio();
    var index = (ratio * 10000).round();
    UserService.instance.updateNovelHistory(
      novelId: novelId,
      chapterId: chapter.chapterId,
      index: index,
      total: contentLength,
      novelCover: novelCover,
      novelName: novelTitle,
      chapterName: chapter.chapterName,
      volumeId: chapter.volumeId,
      volumeName: chapter.volumeName,
    );
  }

  /// 下一章
  void nextChapter() {
    if (chapterIndex.value == chapters.length - 1) {
      SmartDialog.showToast("后面没有了");
      return;
    }

    uploadHistory();
    chapterIndex.value += 1;
    loadContent();
  }

  /// 上一章
  void forwardChapter() {
    if (chapterIndex.value == 0) {
      SmartDialog.showToast("前面没有了");
      return;
    }

    uploadHistory();
    chapterIndex.value -= 1;
    loadContent();
  }

  /// 下一页
  void nextPage() {
    if (direction.value == ReaderDirection.kUpToDown) {
      return;
    }
    var value = currentIndex.value;
    var max = maxPage.value;
    if (value >= max - 1) {
      nextChapter();
    } else {
      jumpToPage(value + 1, anime: true);
    }
  }

  /// 上一页
  void forwardPage() {
    if (direction.value == ReaderDirection.kUpToDown) {
      return;
    }
    var value = currentIndex.value;

    if (value == 0) {
      forwardChapter();
    } else {
      jumpToPage(value - 1, anime: true);
    }
  }

  /// 跳转页数
  void jumpToPage(int page, {bool anime = false}) {
    //竖向
    if (direction.value == ReaderDirection.kUpToDown) {
      final viewportHeight = scrollController.position.viewportDimension;
      scrollController.jumpTo(viewportHeight * page);
    } else {
      anime && pageAnimation
          ? pageController.animateToPage(page,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic)
          : pageController.jumpToPage(page);
    }
  }

  /// 显示设置
  void showSettings() {
    setShowControls();
    final darkTheme = AppStyle.m3eDarkTheme;
    final colorScheme = darkTheme.colorScheme;
    showPredictiveM3EModalBottomSheet(
      context: Get.overlayContext ?? Get.context!,
      constraints: const BoxConstraints(maxWidth: 520),
      isScrollControlled: true,
      builder: (context) => M3EBottomSheet(
        style: darkTheme.extension<M3EBottomSheetThemeData>()?.style,
        backgroundColor: colorScheme.surfaceContainerLow,
        title: Text(
          "阅读设置",
          style: darkTheme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        actions: [
          Theme(
            data: darkTheme,
            child: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close),
            ),
          ),
        ],
        child: Theme(
          data: darkTheme,
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.65,
            child: Obx(
              () => ListView(
                padding: EdgeInsets.zero,
                children: [
                  M3ESegmentedColumn(
                    padding: EdgeInsets.zero,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            const Expanded(child: Text("阅读方向")),
                            M3EToggleButtonGroup(
                              type: M3EButtonGroupType.connected,
                              size: M3EButtonSize.xs,
                              selectedIndex: settings.novelReaderDirection.value ==
                                      ReaderDirection.kLeftToRight
                                  ? 0
                                  : settings.novelReaderDirection.value ==
                                          ReaderDirection.kRightToLeft
                                      ? 1
                                      : 2,
                              onSelectedIndexChanged: (idx) {
                                if (idx == 0) {
                                  setDirection(ReaderDirection.kLeftToRight);
                                } else if (idx == 1) {
                                  setDirection(ReaderDirection.kRightToLeft);
                                } else if (idx == 2) {
                                  setDirection(ReaderDirection.kUpToDown);
                                }
                              },
                              actions: const [
                                M3EToggleButtonGroupAction(
                                  icon: Icon(Remix.arrow_right_line, size: 16),
                                ),
                                M3EToggleButtonGroupAction(
                                  icon: Icon(Remix.arrow_left_line, size: 16),
                                ),
                                M3EToggleButtonGroupAction(
                                  icon: Icon(Remix.arrow_down_line, size: 16),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            const Expanded(child: Text("阅读主题")),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: AppColor.novelThemes.keys.map((e) {
                                final selected =
                                    settings.novelReaderTheme.value == e;
                                return GestureDetector(
                                  onTap: () {
                                    settings.setNovelReaderTheme(e);
                                  },
                                  child: Container(
                                    margin: AppStyle.edgeInsetsL8,
                                    height: 34,
                                    width: 34,
                                    decoration: BoxDecoration(
                                      color: AppColor.novelThemes[e]!.first,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: selected
                                            ? colorScheme.primary
                                            : colorScheme.outlineVariant,
                                        width: selected ? 2.5 : 1,
                                      ),
                                    ),
                                    child: selected
                                        ? Icon(
                                            Icons.check,
                                            size: 16,
                                            color:
                                                AppColor.novelThemes[e]!.last,
                                          )
                                        : null,
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                      SwitchListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        value: settings.novelReaderLeftHandMode.value,
                        onChanged: (e) {
                          settings.setNovelReaderLeftHandMode(e);
                        },
                        title: const Text("操作反转"),
                        subtitle: const Text("点击左侧下一页，右侧上一页"),
                      ),
                      SwitchListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        value: settings.novelReaderFullScreen.value,
                        onChanged: (e) {
                          settings.setNovelReaderFullScreen(e);
                          if (e) {
                            setFull();
                          } else {
                            exitFull();
                          }
                        },
                        title: const Text("隐藏状态栏"),
                        subtitle: const Text("全屏沉浸阅读"),
                      ),
                      SwitchListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        value: settings.novelReaderShowStatus.value,
                        onChanged: (e) {
                          settings.setNovelReaderShowStatus(e);
                        },
                        title: const Text("显示状态信息"),
                      ),
                      SwitchListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        value: settings.novelReaderPageAnimation.value,
                        onChanged: (e) {
                          settings.setNovelReaderPageAnimation(e);
                        },
                        title: const Text("翻页动画"),
                      ),
                      SwitchListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        value: settings.novelReaderVolumeKeyTurnPage.value,
                        onChanged: (e) {
                          settings.setNovelReaderVolumeKeyTurnPage(e);
                        },
                        title: const Text("音量键翻页"),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Expanded(child: Text("字体大小")),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colorScheme.secondaryContainer,
                                    borderRadius: AppStyle.radiusFull,
                                  ),
                                  child: Text(
                                    "${settings.novelReaderFontSize.value}",
                                    style: TextStyle(
                                      color: colorScheme.onSecondaryContainer,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            M3ESlider(
                              min: 10,
                              max: 36,
                              divisions: 26,
                              value: settings.novelReaderFontSize.value
                                  .toDouble()
                                  .clamp(10, 36),
                              label: "${settings.novelReaderFontSize.value}",
                              onChanged: (v) {
                                settings.setNovelReaderFontSize(v.round());
                              },
                            ),
                          ],
                        ),
                      ),
                      ListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        title: const Text("字体"),
                        subtitle: Text(settings.novelReaderFontName),
                        onTap: showFontDialog,
                        trailing: const Icon(Icons.chevron_right),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Expanded(child: Text("行距")),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colorScheme.secondaryContainer,
                                    borderRadius: AppStyle.radiusFull,
                                  ),
                                  child: Text(
                                    settings.novelReaderLineSpacing.value
                                        .toStringAsFixed(1),
                                    style: TextStyle(
                                      color: colorScheme.onSecondaryContainer,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            M3ESlider(
                              min: 1.0,
                              max: 3.0,
                              divisions: 20,
                              value: settings.novelReaderLineSpacing.value
                                  .clamp(1.0, 3.0),
                              label: settings.novelReaderLineSpacing.value
                                  .toStringAsFixed(1),
                              onChanged: (v) {
                                settings.setNovelReaderLineSpacing(
                                  double.parse(v.toStringAsFixed(1)),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 设置阅读方向
  void setDirection(int value) {
    settings.setNovelReaderDirection(value);
    direction.value = value;
  }

  void showFontDialog() {
    final darkTheme = AppStyle.m3eDarkTheme;
    DialogUtils.showAppDialog(
      Theme(
        data: darkTheme,
        child: Obx(
          () => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: AppStyle.radius28),
            title: const Text("选择字体"),
            contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  M3ESegmentedColumn(
                    outerRadius: 20,
                    innerRadius: 4,
                    gap: 3,
                    padding: EdgeInsets.zero,
                    children: [
                      ListTile(
                        title: const Text("系统默认"),
                        trailing: settings.novelReaderFontPath.value.isEmpty
                            ? Icon(Icons.check_circle,
                                color: darkTheme.colorScheme.primary)
                            : const Icon(Icons.radio_button_unchecked),
                        onTap: () async {
                          Get.back();
                          await settings.setNovelReaderFontPath('');
                        },
                      ),
                      ...settings.novelReaderFontPaths.map(
                        (path) {
                          final selected =
                              settings.novelReaderFontPath.value == path;
                          return ListTile(
                            title:
                                Text(NovelFontService.instance.getFontName(path)),
                            leading: selected
                                ? Icon(Icons.check_circle,
                                    color: darkTheme.colorScheme.primary)
                                : const Icon(Icons.radio_button_unchecked),
                            trailing: IconButton(
                              tooltip: "删除字体",
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => deleteFont(path),
                            ),
                            onTap: () async {
                              Get.back();
                              await settings.setNovelReaderFontPath(path);
                            },
                          );
                        },
                      ),
                    ],
                  ),
                  AppStyle.vGap12,
                  SizedBox(
                    width: double.infinity,
                    child: M3EButton.icon(
                      style: M3EButtonStyle.tonal,
                      size: M3EButtonSize.sm,
                      onPressed: () async {
                        Get.back();
                        try {
                          final path =
                              await NovelFontService.instance.pickAndInstallFont(
                            existingFontPaths: settings.novelReaderFontPaths,
                          );
                          if (path != null) {
                            await settings.addNovelReaderFontPath(path);
                          }
                        } catch (e) {
                          SmartDialog.showToast(e.toString());
                        }
                      },
                      icon: const Icon(Icons.add),
                      label: const Text("导入字体"),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> deleteFont(String path) async {
    final fontName = NovelFontService.instance.getFontName(path);
    final result = await DialogUtils.showAlertDialog(
      "删除后需要重新导入才能再次使用。",
      title: "删除字体「$fontName」？",
      confirm: "删除",
    );
    if (!result) {
      return;
    }
    try {
      await settings.deleteNovelReaderFontPath(path);
      SmartDialog.showToast("删除成功");
    } catch (e) {
      SmartDialog.showToast(e.toString());
    }
  }

  /// 显示目录
  void showMenu() {
    setShowControls();
    final darkTheme = AppStyle.m3eDarkTheme;
    final colorScheme = darkTheme.colorScheme;
    showPredictiveM3EModalBottomSheet(
      context: Get.overlayContext ?? Get.context!,
      constraints: const BoxConstraints(maxWidth: 520),
      isScrollControlled: true,
      builder: (context) => M3EBottomSheet(
        style: darkTheme.extension<M3EBottomSheetThemeData>()?.style,
        backgroundColor: colorScheme.surfaceContainerLow,
        title: Text(
          "目录 (${chapters.length})",
          style: darkTheme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        actions: [
          Theme(
            data: darkTheme,
            child: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close),
            ),
          ),
        ],
        child: Theme(
          data: darkTheme,
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.62,
            child: ScrollablePositionedList.separated(
              initialScrollIndex: chapterIndex.value,
              itemCount: chapters.length,
              separatorBuilder: (_, i) => AppStyle.vGap4,
              itemBuilder: (_, i) {
                var item = chapters[i];
                final selected = i == chapterIndex.value;
                return Material(
                  color: selected
                      ? colorScheme.primaryContainer
                      : colorScheme.surfaceContainerHigh,
                  borderRadius: AppStyle.radius16,
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    selected: selected,
                    title: Text(
                      item.chapterName,
                      style: TextStyle(
                        color: selected
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onSurface,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    subtitle: Text(
                      item.volumeName,
                      style: TextStyle(
                        color: selected
                            ? colorScheme.onPrimaryContainer
                                .withValues(alpha: 0.8)
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                    onTap: () {
                      uploadHistory();
                      chapterIndex.value = i;
                      loadContent();
                      Navigator.of(context).pop();
                    },
                  ),
                );
              },
            ),
          ),
        ),
      ),
      routeSettings: const RouteSettings(name: "/modalBottomSheet"),
    );
  }

  /// 设置显示/隐藏控制按钮
  void setShowControls() {
    if (settings.novelReaderFullScreen.value) {
      if (showControls.value) {
        setFull();
      } else {
        setFullEdge();
      }
    }
    Future.delayed(const Duration(milliseconds: 100), () {
      showControls.value = !showControls.value;
    });
  }

  /// 进入全屏
  void setFull() {
    ReaderSystemUiService.setStatusBarHidden(true);
  }

  /// 进入全屏edgeToEdge模式
  void setFullEdge() {
    ReaderSystemUiService.setStatusBarHidden(false);
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
    ));
  }

  /// 退出全屏
  void exitFull() {
    ReaderSystemUiService.setStatusBarHidden(false);
  }

  int _historyIndexForCurrentChapter() {
    var history = DBService.instance.getNovelHistory(novelId);
    if (history == null || history.chapterId != chapter.chapterId) {
      return 0;
    }
    return history.index;
  }

  double currentProgressRatio() {
    if (direction.value == ReaderDirection.kUpToDown) {
      if (scrollController.hasClients &&
          scrollController.position.maxScrollExtent > 0) {
        return (scrollController.position.pixels /
                scrollController.position.maxScrollExtent)
            .clamp(0.0, 1.0);
      }
      return progress.value.clamp(0.0, 1.0);
    }

    var max = maxPage.value;
    if (max <= 1) {
      return 0.0;
    }
    return (currentIndex.value / (max - 1)).clamp(0.0, 1.0);
  }

  void restoreHistoryPosition() {
    if (_restoreIndex <= 0) {
      return;
    }
    var ratio = (_restoreIndex / 10000).clamp(0.0, 1.0);
    if (ratio <= 0) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tryRestoreByRatio(ratio, retry: 0);
    });
  }

  void _tryRestoreByRatio(double ratio, {required int retry}) {
    if (direction.value == ReaderDirection.kUpToDown) {
      if (!scrollController.hasClients) {
        if (retry < 10) {
          Future.delayed(
            const Duration(milliseconds: 80),
            () => _tryRestoreByRatio(ratio, retry: retry + 1),
          );
        }
        return;
      }
      var maxExtent = scrollController.position.maxScrollExtent;
      if (maxExtent > 0) {
        scrollController.jumpTo(maxExtent * ratio);
      }
      return;
    }

    if (!pageController.hasClients) {
      if (retry < 10) {
        Future.delayed(
          const Duration(milliseconds: 80),
          () => _tryRestoreByRatio(ratio, retry: retry + 1),
        );
      }
      return;
    }

    var max = maxPage.value;
    if (max <= 0 && pageController.position.viewportDimension > 0) {
      max = (pageController.position.maxScrollExtent /
                  pageController.position.viewportDimension)
              .round() +
          1;
    }
    if (max <= 0) {
      if (retry < 10) {
        Future.delayed(
          const Duration(milliseconds: 80),
          () => _tryRestoreByRatio(ratio, retry: retry + 1),
        );
      }
      return;
    }
    var target = ((max - 1) * ratio).round().clamp(0, max - 1);
    jumpToPage(target);
    currentIndex.value = target;
  }

  void keyDown(LogicalKeyboardKey key) {
    if (!Platform.isAndroid && settings.novelReaderVolumeKeyTurnPage.value) {
      if (key == LogicalKeyboardKey.audioVolumeUp) {
        forwardPage();
        return;
      } else if (key == LogicalKeyboardKey.audioVolumeDown) {
        nextPage();
        return;
      }
    }
    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.pageUp) {
      forwardPageByInput();
    } else if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.pageDown) {
      nextPageByInput();
    }
  }

  void forwardPageByInput() {
    if (leftHandMode) {
      nextPage();
    } else {
      forwardPage();
    }
  }

  void nextPageByInput() {
    if (leftHandMode) {
      forwardPage();
    } else {
      nextPage();
    }
  }
}
