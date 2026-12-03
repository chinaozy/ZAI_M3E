import 'dart:async';
import 'dart:io';

import 'package:battery_plus/battery_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:zai_m3e/app/app_constant.dart';
import 'package:zai_m3e/app/app_error.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/controller/base_controller.dart';
import 'package:zai_m3e/app/log.dart';
import 'package:zai_m3e/app/utils.dart';
import 'package:zai_m3e/models/comic/chapter_info.dart';
import 'package:zai_m3e/models/comic/detail_info.dart';
import 'package:zai_m3e/models/comic/view_point_model.dart';
import 'package:zai_m3e/requests/comic_request.dart';
import 'package:zai_m3e/services/app_settings_service.dart';
import 'package:zai_m3e/widgets/predictive_back_widgets.dart';
import 'package:zai_m3e/services/db_service.dart';
import 'package:zai_m3e/services/reader_system_ui_service.dart';
import 'package:zai_m3e/services/reader_volume_key_service.dart';
import 'package:zai_m3e/services/user_service.dart';
import 'package:zai_m3e/widgets/custom_header.dart';
import 'package:zai_m3e/widgets/status/app_empty_widget.dart';

class ComicReaderController extends BaseController {
  /// 是否为条漫
  final bool isLongComic;
  final int comicId;
  final String comicTitle;
  final String comicCover;
  final ComicDetailChapterItem chapter;
  final List<ComicDetailChapterItem> chapters;
  final FocusNode focusNode = FocusNode();
  final ComicRequest request = ComicRequest();
  ComicReaderController({
    required this.comicId,
    required this.comicTitle,
    required this.chapters,
    required this.chapter,
    required this.comicCover,
    required this.isLongComic,
  }) {
    chapterIndex.value = chapters.indexOf(chapter);
  }

  /// APP设置控制器
  final settings = AppSettingsService.instance;

  /// 预加载控制器
  final PageController preloadPageController = PageController();

  /// 上下模式控制器
  final ItemScrollController itemScrollController = ItemScrollController();

  /// 监听上下滚动
  final ItemPositionsListener itemPositionsListener =
      ItemPositionsListener.create();

  /// 章节详情
  Rx<ComicChapterDetail> detail =
      Rx<ComicChapterDetail>(ComicChapterDetail.empty());

  /// 连接信息监听
  StreamSubscription<List<ConnectivityResult>>? connectivitySubscription;

  /// 电量信息监听
  StreamSubscription<BatteryState>? batterySubscription;

  /// 时钟定时器
  Timer? _clockTimer;

  /// 当处于放大图片时，锁定滑动手势
  var lockSwipe = false.obs;

  /// 当前章节索引
  var chapterIndex = 0.obs;

  /// 当前页面
  var currentIndex = 0.obs;

  /// 初始化
  var initialIndex = 0;

  /// 是否显示控制器
  var showControls = false.obs;

  /// 阅读方向
  var direction = 0.obs;

  /// 左手模式
  bool get leftHandMode => settings.comicReaderLeftHandMode.value;

  /// 翻页动画
  bool get pageAnimation => settings.comicReaderPageAnimation.value;

  /// 观点、吐槽
  RxList<ComicViewPointModel> viewPoints = RxList<ComicViewPointModel>();

  /// 连接类型
  Rx<ConnectivityResult> connectivityType =
      Rx<ConnectivityResult>(ConnectivityResult.other);

  /// 电量信息
  Rx<int> batteryLevel = 0.obs;

  /// 显示电量
  RxBool showBattery = true.obs;

  /// 当前时间（HH:mm）
  RxString currentTime = "".obs;

  /// 已观测到的竖向模式每页高度（占视口高度比例）
  final Map<int, double> _verticalItemHeightRatios = <int, double>{};

  @override
  void onInit() {
    initConnectivity();
    initBattery();
    initClock();
    if (isLongComic) {
      direction.value = ReaderDirection.kUpToDown;
    } else {
      direction.value = settings.comicReaderDirection.value;
    }

    if (settings.comicReaderFullScreen.value) {
      setFull();
    } else {
      exitFull();
    }

    ReaderVolumeKeyService.instance.start(
      enabled: settings.comicReaderVolumeKeyTurnPage.value,
      onVolumeUp: forwardPage,
      onVolumeDown: nextPage,
    );

    itemPositionsListener.itemPositions.addListener(updateItemPosition);
    loadDetail();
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

  @override
  void onClose() {
    focusNode.dispose();
    _clockTimer?.cancel();
    connectivitySubscription?.cancel();
    batterySubscription?.cancel();
    ReaderVolumeKeyService.instance.stop();
    exitFull();
    itemPositionsListener.itemPositions.removeListener(updateItemPosition);
    uploadHistory();
    super.onClose();
  }

  double _estimatedVerticalHeightRatio(int index) {
    final measured = _verticalItemHeightRatios[index];
    if (measured != null && measured > 0) {
      return measured;
    }
    final urls = detail.value.pageUrls;
    if (index >= 0 && index < urls.length && urls[index] == 'TC') {
      return 0.35;
    }
    var sum = 0.0;
    var count = 0;
    _verticalItemHeightRatios.forEach((i, ratio) {
      if (ratio > 0 && !(i >= 0 && i < urls.length && urls[i] == 'TC')) {
        sum += ratio;
        count++;
      }
    });
    return count > 0 ? sum / count : 0.65;
  }

  /// 从末尾（含吐槽页）向前累加页面高度，直到刚好超过一屏（> 1.0），
  /// 返回该起始页索引；若整章不足一屏则返回 pageCount。
  @visibleForTesting
  static int resolveVerticalTailStartIndex({
    required int pageCount,
    required double Function(int index) heightRatioOf,
  }) {
    if (pageCount <= 1) {
      return pageCount;
    }
    var acc = 0.0;
    for (var i = pageCount - 1; i >= 0; i--) {
      acc += heightRatioOf(i).clamp(0.0, double.infinity);
      if (acc > 1.0) {
        return i == 0 ? 1 : i;
      }
    }
    return pageCount;
  }

  int verticalTailStartIndex() {
    return resolveVerticalTailStartIndex(
      pageCount: detail.value.pageUrls.length,
      heightRatioOf: _estimatedVerticalHeightRatio,
    );
  }

  @visibleForTesting
  static int resolveVerticalCurrentIndex({
    required Iterable<ItemPosition> positions,
    required int pageCount,
    required int tailStartIndex,
  }) {
    if (pageCount <= 0) {
      return 0;
    }
    final pageItems =
        positions.where((p) => p.index >= 0 && p.index < pageCount).toList();
    if (pageItems.isEmpty) {
      return 0;
    }

    int? bottomCandidate;
    for (final pos in pageItems) {
      if (pos.index >= tailStartIndex && pos.itemTrailingEdge <= 1.005) {
        if (bottomCandidate == null || pos.index > bottomCandidate) {
          bottomCandidate = pos.index;
        }
      }
    }
    if (bottomCandidate != null) {
      return bottomCandidate;
    }

    ItemPosition? topPos;
    for (final pos in pageItems) {
      if (pos.itemTrailingEdge > 0) {
        if (topPos == null || pos.itemTrailingEdge < topPos.itemTrailingEdge) {
          topPos = pos;
        }
      }
    }
    var index = topPos?.index ?? pageItems.first.index;
    if (tailStartIndex > 0 &&
        tailStartIndex < pageCount &&
        index >= tailStartIndex) {
      index = tailStartIndex - 1;
    }
    return index.clamp(0, pageCount - 1);
  }

  void updateItemPosition() {
    if (direction.value != ReaderDirection.kUpToDown) {
      return;
    }
    final pageCount = detail.value.pageUrls.length;
    if (pageCount <= 0) {
      return;
    }
    final items = itemPositionsListener.itemPositions.value;
    if (items.isEmpty) {
      return;
    }

    for (final pos in items) {
      if (pos.index >= 0 && pos.index < pageCount) {
        final h = pos.itemTrailingEdge - pos.itemLeadingEdge;
        if (h > 0) {
          _verticalItemHeightRatios[pos.index] = h;
        }
      }
    }

    final tailStart = verticalTailStartIndex();
    currentIndex.value = resolveVerticalCurrentIndex(
      positions: items,
      pageCount: pageCount,
      tailStartIndex: tailStart,
    );
  }

  /// 加载信息
  void loadDetail() async {
    try {
      pageLoadding.value = true;
      pageError.value = false;
      _verticalItemHeightRatios.clear();

      detail.value = ComicChapterDetail.empty();
      var chapterId = chapters[chapterIndex.value].chapterId;
      if (chapters[chapterIndex.value].isVip) {
        //禁止观看VIP章节
        throw AppError("请使用动漫之家官方APP观看VIP章节");
      }
      loadViewPoints();

      var result = await request.chapterDetail(
        comicId: comicId,
        chapterId: chapterId,
        useHD: AppSettingsService.instance.comicReaderHD.value,
      );
      var his = DBService.instance.getComicHistory(comicId);
      if (his != null && his.chapterId == chapterId && his.page != 0) {
        var hisIndex = (his.page - 1) < 0 ? 0 : his.page - 1;
        if (hisIndex >= result.pageUrls.length - 1) {
          hisIndex = 0;
        }
        initialIndex = hisIndex;
      } else {
        initialIndex = 0;
      }
      currentIndex.value = initialIndex;
      if (settings.comicReaderShowViewPoint.value) {
        result.pageUrls.add("TC");
      }

      detail.value = result;
      Future.delayed(const Duration(milliseconds: 100), () {
        jumpToPage(initialIndex);
      });
      //上传记录
      uploadHistory();
    } catch (e) {
      pageError.value = true;
      errorMsg.value = e.toString();
      setShowControls();
    } finally {
      pageLoadding.value = false;
    }
  }

  /// 加载吐槽、观点
  void loadViewPoints() async {
    try {
      viewPoints.clear();
      var result = await request.viewPoints(
        comicId: comicId,
        chapterId: chapters[chapterIndex.value].chapterId,
      );
      result.sort((a, b) => b.num.value.compareTo(a.num.value));
      viewPoints.value = result;
    } catch (e) {
      //SmartDialog.showToast("读取吐槽失败");
      Log.logPrint(e.toString());
    }
  }

  /// 设置显示/隐藏控制按钮
  void setShowControls() {
    if (settings.comicReaderFullScreen.value) {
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

  /// 显示目录
  void showMenu() async {
    setShowControls();
    final darkTheme = AppStyle.m3eDarkTheme;
    final colorScheme = darkTheme.colorScheme;
    showPredictiveM3EModalBottomSheet(
      context: Get.overlayContext ?? Get.context!,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 520),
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
                      item.chapterTitle,
                      style: TextStyle(
                        color: selected
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onSurface,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    subtitle: item.updateTime != 0
                        ? Text(
                            "更新于${Utils.formatTimestampToDate(item.updateTime)}",
                            style: TextStyle(
                              color: selected
                                  ? colorScheme.onPrimaryContainer
                                      .withValues(alpha: 0.8)
                                  : colorScheme.onSurfaceVariant,
                            ),
                          )
                        : null,
                    onTap: () {
                      chapterIndex.value = i;
                      loadDetail();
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

  /// 下一章
  void nextChapter() {
    if (chapterIndex.value == chapters.length - 1) {
      SmartDialog.showToast("后面没有了");
      return;
    }

    chapterIndex.value += 1;
    loadDetail();
  }

  /// 上一章
  void forwardChapter() {
    if (chapterIndex.value == 0) {
      SmartDialog.showToast("前面没有了");
      return;
    }

    chapterIndex.value -= 1;
    loadDetail();
  }

  /// 下一页
  void nextPage() {
    var value = currentIndex.value;
    Log.w("下一页$value");
    var max = detail.value.pageUrls.length;
    if (value >= max - 1) {
      nextChapter();
    } else {
      jumpToPage(value + 1, anime: true);
    }
  }

  /// 上一页
  void forwardPage() {
    var value = currentIndex.value;
    Log.w("上一页$value");
    if (value == 0) {
      forwardChapter();
    } else {
      jumpToPage(value - 1, anime: true);
    }
  }

  /// 跳转页数
  void jumpToPage(int page, {bool anime = false}) {
    final pageCount = detail.value.pageUrls.length;
    if (pageCount <= 0) {
      return;
    }
    final targetPage = page.clamp(0, pageCount - 1);
    //竖向
    if (direction.value == ReaderDirection.kUpToDown) {
      if (!itemScrollController.isAttached) {
        return;
      }
      final tailStart = verticalTailStartIndex();
      if (targetPage >= tailStart) {
        itemScrollController.jumpTo(index: targetPage + 1, alignment: 1.0);
      } else {
        itemScrollController.jumpTo(index: targetPage, alignment: 0.0);
      }
      currentIndex.value = targetPage;
    } else {
      anime && pageAnimation
          ? preloadPageController.animateToPage(targetPage,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic)
          : preloadPageController.jumpToPage(targetPage);
    }
  }

  /// 查看吐槽
  void showComment({bool autoFocusInput = false}) {
    setShowControls();
    final TextEditingController tucaoController = TextEditingController();
    final darkTheme = AppStyle.m3eDarkTheme;
    final colorScheme = darkTheme.colorScheme;
    showPredictiveM3EModalBottomSheet(
      context: Get.overlayContext ?? Get.context!,
      constraints: const BoxConstraints(maxWidth: 520),
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) {
        final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
        final screenHeight = MediaQuery.sizeOf(context).height;
        final topPadding = MediaQuery.paddingOf(context).top;
        final bodyHeight = (screenHeight - viewInsetsBottom - topPadding - 140)
            .clamp(160.0, screenHeight * 0.65);
        return M3EBottomSheet(
          style: darkTheme.extension<M3EBottomSheetThemeData>()?.style,
          backgroundColor: colorScheme.surfaceContainerLow,
          title: Obx(
            () => Text(
              "吐槽 (${viewPoints.length})",
              style: darkTheme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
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
          child: AnimatedPadding(
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            padding: EdgeInsets.only(bottom: viewInsetsBottom),
            child: Theme(
              data: darkTheme,
              child: SizedBox(
                height: bodyHeight,
                child: Column(
                  children: [
                    Expanded(
                      child: EasyRefresh(
                        header: const M3ERefreshHeader(),
                        onRefresh: () async {
                          loadViewPoints();
                        },
                        child: Obx(
                          () => viewPoints.isEmpty
                              ? ListView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  children: const [
                                    SizedBox(height: 36),
                                    M3EEmptyViewPointsWidget(),
                                  ],
                                )
                              : settings.comicReaderOldViewPoint.value
                                  ? SingleChildScrollView(
                                      physics:
                                          const AlwaysScrollableScrollPhysics(),
                                      child: SelectionArea(
                                        child: Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          children:
                                              viewPoints.map<Widget>((item) {
                                            return Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 6,
                                              ),
                                              decoration: BoxDecoration(
                                                color: colorScheme
                                                    .primaryContainer,
                                                borderRadius:
                                                    AppStyle.radiusFull,
                                              ),
                                              child: Text(
                                                item.content,
                                                style: TextStyle(
                                                  color: colorScheme
                                                      .onPrimaryContainer,
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                      ),
                                    )
                                  : SelectionArea(
                                      child: ListView.separated(
                                        padding: EdgeInsets.zero,
                                        itemCount: viewPoints.length,
                                        separatorBuilder: (_, i) =>
                                            AppStyle.vGap8,
                                        itemBuilder: (_, i) {
                                          var item = viewPoints[i];
                                          return Container(
                                            padding: AppStyle.edgeInsetsA12,
                                            decoration: BoxDecoration(
                                              color: colorScheme
                                                  .surfaceContainerHigh,
                                              borderRadius: AppStyle.radius16,
                                            ),
                                            child: Text(
                                              item.content,
                                              style: TextStyle(
                                                color: colorScheme.onSurface,
                                                fontSize: 15,
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                        ),
                      ),
                    ),
                    AppStyle.vGap12,
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: tucaoController,
                            autofocus: autoFocusInput,
                            textInputAction: TextInputAction.send,
                            style: TextStyle(color: colorScheme.onSurface),
                            onSubmitted: (e) {
                              sendViewPoint(e);
                            },
                            decoration: InputDecoration(
                              hintText: "发表吐槽",
                              isDense: true,
                              filled: true,
                              fillColor: colorScheme.surfaceContainerHigh,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: AppStyle.radiusFull,
                                borderSide: BorderSide.none,
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: AppStyle.radiusFull,
                                borderSide: BorderSide(
                                  color: colorScheme.primary,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                        AppStyle.hGap8,
                        M3EButton(
                          style: M3EButtonStyle.filled,
                          size: M3EButtonSize.sm,
                          onPressed: () {
                            sendViewPoint(tucaoController.text);
                          },
                          child: const Text("发布"),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
      routeSettings: const RouteSettings(name: "/modalBottomSheet"),
    ).whenComplete(() => tucaoController.dispose());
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
            height: MediaQuery.of(context).size.height * 0.58,
            child: Obx(
              () => ListView(
                padding: EdgeInsets.zero,
                children: [
                  M3ESegmentedColumn(
                    padding: EdgeInsets.zero,
                    children: [
                      SwitchListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        value: settings.comicReaderHD.value,
                        onChanged: (e) {
                          settings.setComicReaderHD(e);
                          loadDetail();
                        },
                        title: const Text("优先加载高清图"),
                        subtitle: const Text("部分单行本可能未分页"),
                      ),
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
                              selectedIndex: direction.value ==
                                      ReaderDirection.kLeftToRight
                                  ? 0
                                  : direction.value ==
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
                      SwitchListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        value: settings.comicReaderLeftHandMode.value,
                        onChanged: (e) {
                          settings.setComicReaderLeftHandMode(e);
                        },
                        title: const Text("操作反转"),
                        subtitle: const Text("点击左侧下一页，右侧上一页"),
                      ),
                      SwitchListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        value: settings.comicReaderFullScreen.value,
                        onChanged: (e) {
                          settings.setComicReaderFullScreen(e);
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
                        value: settings.comicReaderShowStatus.value,
                        onChanged: (e) {
                          settings.setComicReaderShowStatus(e);
                        },
                        title: const Text("显示状态信息"),
                      ),
                      SwitchListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        value: settings.comicReaderShowViewPoint.value,
                        onChanged: (e) {
                          settings.setComicReaderShowViewPoint(e);
                          setShowViewPoint(e);
                        },
                        title: const Text("显示吐槽"),
                      ),
                      SwitchListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        value: settings.comicReaderPageAnimation.value,
                        onChanged: (e) {
                          settings.setComicReaderPageAnimation(e);
                        },
                        title: const Text("翻页动画"),
                      ),
                      SwitchListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        value: settings.comicReaderVolumeKeyTurnPage.value,
                        onChanged: (e) {
                          settings.setComicReaderVolumeKeyTurnPage(e);
                        },
                        title: const Text("音量键翻页"),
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

  void setDirection(int value) {
    initialIndex = currentIndex.value;
    if (!isLongComic) {
      settings.setComicReaderDirection(value);
    }
    direction.value = value;
    if (initialIndex != 0) {
      Future.delayed(const Duration(milliseconds: 200), () {
        jumpToPage(initialIndex);
      });
    }
  }

  void setShowViewPoint(bool value) {
    if (value) {
      if (!detail.value.pageUrls.contains("TC")) {
        detail.update((val) {
          val!.pageUrls.add("TC");
        });
      }
    } else {
      if (detail.value.pageUrls.contains("TC")) {
        detail.update((val) {
          val!.pageUrls.remove("TC");
        });
      }
    }
  }

  void uploadHistory() {
    var chapter = chapters[chapterIndex.value];
    UserService.instance.updateComicHistory(
      comicId: comicId,
      chapterId: chapter.chapterId,
      page: currentIndex.value + 1,
      comicName: comicTitle,
      comicCover: comicCover,
      chapterName: chapter.chapterTitle,
    );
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

  void likeViewPoint(ComicViewPointModel item) async {
    try {
      await request.likeViewPoint(comicId: comicId, id: item.id);

      item.num.value += 1;
    } catch (e) {
      SmartDialog.showToast(e.toString());
    }
  }

  void sendViewPoint(String content) async {
    if (!await UserService.instance.login()) {
      SmartDialog.showToast("请先登录");
      return;
    }
    if (content.isEmpty) {
      SmartDialog.showToast("内容不能为空");
      return;
    }
    Get.back();
    try {
      SmartDialog.showLoading();
      await request.sendViewPoint(
        comicId: comicId,
        chapterId: chapters[chapterIndex.value].chapterId,
        content: content,
        page: currentIndex.value + 1,
      );
      loadViewPoints();
    } catch (e) {
      SmartDialog.showToast(e.toString());
    } finally {
      SmartDialog.dismiss(status: SmartStatus.loading);
    }
  }

  void keyDown(LogicalKeyboardKey key) {
    if (!Platform.isAndroid && settings.comicReaderVolumeKeyTurnPage.value) {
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
