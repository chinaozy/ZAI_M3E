import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_ui/material_ui.dart' as mui;
import 'package:photo_view/photo_view.dart';
import 'package:remixicon/remixicon.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:zai_m3e/app/app_constant.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/dialog_utils.dart';
import 'package:zai_m3e/app/m3e_theme.dart';
import 'package:zai_m3e/app/utils.dart';
import 'package:zai_m3e/modules/comic/reader/comic_reader_controller.dart';
import 'package:zai_m3e/modules/comic/reader/comic_reader_page.dart';
import 'package:zai_m3e/modules/novel/reader/novel_horizontal_reader.dart';
import 'package:zai_m3e/requests/common_request.dart';
import 'package:zai_m3e/routes/deep_link_resolver.dart';
import 'package:zai_m3e/widgets/custom_header.dart';
import 'package:zai_m3e/widgets/animated_indexed_stack.dart';
import 'package:zai_m3e/widgets/expandable_selectable_text.dart';
import 'package:zai_m3e/widgets/m3e_get_material_app.dart';
import 'package:zai_m3e/widgets/m3e_pill_tab_bar.dart';
import 'package:zai_m3e/widgets/predictive_back_widgets.dart';
import 'package:zai_m3e/widgets/reader_preload_page_view.dart';
import 'package:zai_m3e/widgets/recent_search_section.dart';
import 'package:zai_m3e/widgets/status/app_empty_widget.dart';

void main() {
  group('M3EThemeBuilder', () {
    test('seed presets and variant helpers return expected defaults', () {
      expect(M3EThemeBuilder.seedPresets.length, 6);
      expect(M3EThemeBuilder.supportedVariants.length, 5);
      expect(
        M3EThemeBuilder.variantFromIndex(-1),
        M3EColorVariant.expressive,
      );
      expect(
        M3EThemeBuilder.variantFromIndex(99),
        M3EColorVariant.expressive,
      );
      for (var i = 0; i < M3EThemeBuilder.supportedVariants.length; i++) {
        final variant = M3EThemeBuilder.variantFromIndex(i);
        expect(variant, M3EThemeBuilder.supportedVariants[i]);
        expect(M3EThemeBuilder.variantLabel(variant), isNotEmpty);
      }
    });

    test('buildM3ETheme builds expected colorScheme and extensions across presets and variants', () {
      for (final preset in M3EThemeBuilder.seedPresets) {
        for (final variant in M3EThemeBuilder.supportedVariants) {
          for (final brightness in Brightness.values) {
            final muiTheme = M3EThemeBuilder.buildM3ETheme(
              brightness: brightness,
              seedColor: preset.color,
              variant: variant,
            );

            expect(muiTheme.colorScheme.brightness, brightness);
            expect(muiTheme.colorScheme.primary, isNotNull);
            expect(muiTheme.colorScheme.surface, isNotNull);
            expect(muiTheme.colorScheme.onSurface, isNotNull);
            expect(muiTheme.colorScheme.surfaceContainerLow, isNotNull);
            expect(muiTheme.colorScheme.secondaryContainer, isNotNull);
            expect(
              muiTheme.extension<M3EBottomSheetThemeData>(),
              isNotNull,
            );
            expect(
              muiTheme.listTileTheme.contentPadding,
              const EdgeInsets.symmetric(horizontal: 16),
            );
          }
        }
      }
    });

    test('eInkMode produces high-contrast monochrome surfaces without splash', () {
      final lightEInk = M3EThemeBuilder.buildM3ETheme(
        brightness: Brightness.light,
        seedColor: M3EThemeBuilder.seedPresets.first.color,
        variant: M3EColorVariant.expressive,
        eInkMode: true,
      );
      expect(lightEInk.colorScheme.surface, Colors.white);
      expect(lightEInk.colorScheme.onSurface, Colors.black);
      expect(lightEInk.splashFactory, mui.NoSplash.splashFactory);

      final darkEInk = M3EThemeBuilder.buildM3ETheme(
        brightness: Brightness.dark,
        seedColor: M3EThemeBuilder.seedPresets.first.color,
        variant: M3EColorVariant.expressive,
        eInkMode: true,
      );
      expect(darkEInk.colorScheme.surface, Colors.black);
      expect(darkEInk.colorScheme.onSurface, Colors.white);
    });
  });

  group('M3E widgets inside M3EGetMaterialApp', () {
    Widget wrapWithTheme(Widget child, {Brightness brightness = Brightness.light}) {
      final muiTheme = M3EThemeBuilder.buildM3ETheme(
        brightness: brightness,
        seedColor: M3EThemeBuilder.seedPresets.first.color,
        variant: M3EColorVariant.expressive,
      );
      return M3EGetMaterialApp(
        theme: muiTheme,
        localizationsDelegates: mui.GlobalMaterialLocalizations.delegates,
        home: Scaffold(body: child),
      );
    }

    testWidgets('renders core M3E indicators, seekbar, segmented list, and floating toolbar',
        (tester) async {
      var selectedIndex = 0;
      var seekValue = 0.4;

      await tester.pumpWidget(
        wrapWithTheme(
          StatefulBuilder(
            builder: (context, setState) {
              return SingleChildScrollView(
                child: Column(
                  children: [
                    const M3EContainedLoadingIndicator(),
                    const M3ELinearWavyProgressIndicator(value: 0.65),
                    M3ESeekbar(
                      value: seekValue,
                      onChanged: (v) => setState(() => seekValue = v),
                    ),
                    M3EToggleButtonGroup(
                      type: M3EButtonGroupType.connected,
                      selectedIndex: selectedIndex,
                      onSelectedIndexChanged: (i) {
                        if (i != null) setState(() => selectedIndex = i);
                      },
                      actions: const [
                        M3EToggleButtonGroupAction(label: Text('日间')),
                        M3EToggleButtonGroupAction(label: Text('夜间')),
                      ],
                    ),
                    M3ESegmentedColumn(
                      children: const [
                        M3EListItem(
                          headline: Text('阅读记录'),
                          supportingText: Text('本地与云端同步'),
                        ),
                        M3EListItem(
                          headline: Text('我的收藏'),
                          supportingText: Text('跨设备漫画收藏'),
                        ),
                      ],
                    ),
                    M3EFabHorizontalFloatingToolbar(
                      expanded: true,
                      floatingActionButton: M3EFab(
                        icon: const Icon(Icons.play_arrow),
                        onPressed: () {},
                      ),
                      content: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed: () {},
                            icon: const Icon(Icons.favorite_border),
                          ),
                          IconButton(
                            onPressed: () {},
                            icon: const Icon(Icons.download_outlined),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );

      await tester.pump();
      expect(find.byType(M3EContainedLoadingIndicator), findsOneWidget);
      expect(find.byType(M3ELinearWavyProgressIndicator), findsOneWidget);
      expect(find.byType(M3ESeekbar), findsOneWidget);
      expect(find.byType(M3ESegmentedColumn), findsOneWidget);
      expect(find.byType(M3EFabHorizontalFloatingToolbar), findsOneWidget);
      expect(find.text('阅读记录'), findsOneWidget);

      await tester.tap(find.text('夜间').first);
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
    });

    testWidgets('opens showM3EModalBottomSheet with M3EBottomSheet in dark theme',
        (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          Builder(
            builder: (context) => Center(
              child: M3EButton(
                onPressed: () {
                  showM3EModalBottomSheet(
                    context: context,
                    builder: (_) => const M3EBottomSheet(
                      title: Text('M3E 主题调色板'),
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('Expressive ColorSpec2026'),
                      ),
                    ),
                  );
                },
                child: const Text('打开面板'),
              ),
            ),
          ),
          brightness: Brightness.dark,
        ),
      );

      await tester.tap(find.text('打开面板'));
      await tester.pumpAndSettle();

      expect(find.text('M3E 主题调色板'), findsOneWidget);
      expect(find.text('Expressive ColorSpec2026'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'renders M3EEmptyViewPointsWidget, M3EExtendedFab, discrete M3ESlider, and M3ECheckedPopupMenuItem',
        (tester) async {
      var sliderValue = 3.0;
      await tester.pumpWidget(
        wrapWithTheme(
          StatefulBuilder(
            builder: (context, setState) {
              return SingleChildScrollView(
                child: Column(
                  children: [
                    const M3EEmptyViewPointsWidget(),
                    M3EExtendedFab(
                      label: '开始阅读',
                      icon: const Icon(Icons.menu_book),
                      size: M3EFabSize.medium,
                      onPressed: () {},
                    ),
                    M3ESlider(
                      min: 1,
                      max: 10,
                      divisions: 9,
                      value: sliderValue,
                      label: '${sliderValue.round()} / 10',
                      onChanged: (v) => setState(() => sliderValue = v),
                    ),
                    M3EPopupMenuButton<int>(
                      itemBuilder: (_) => const [
                        M3ECheckedPopupMenuItem<int>(
                          value: 1,
                          checked: true,
                          child: Text('日排行'),
                        ),
                      ],
                      child: const Text('排行'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );

      await tester.pump();
      expect(find.byType(M3EEmptyViewPointsWidget), findsOneWidget);
      expect(find.text('暂无吐槽'), findsOneWidget);
      expect(find.byType(M3EExtendedFab), findsOneWidget);
      expect(find.byType(M3ESlider), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('pageTransitionsTheme adapts to PredictiveBack vs E-Ink', () {
      final standardTheme = M3EThemeBuilder.buildM3ETheme(
        brightness: Brightness.light,
        eInkMode: false,
      );
      final eInkTheme = M3EThemeBuilder.buildM3ETheme(
        brightness: Brightness.light,
        eInkMode: true,
      );
      final androidBuilder =
          standardTheme.pageTransitionsTheme.builders[TargetPlatform.android];
      expect(
        androidBuilder,
        isA<M3EPredictiveBackPageTransitionsBuilder>(),
      );
      expect(
        eInkTheme.pageTransitionsTheme.builders[TargetPlatform.android],
        isA<mui.FadeUpwardsPageTransitionsBuilder>(),
      );
    });

    testWidgets(
        'ExpandableSelectableText disables inner scroll and keeps text visible while collapsing',
        (tester) async {
      var expanded = true;
      const longText = '第一行简介文本。\n第二行简介文本。\n第三行简介文本。\n第四行简介文本，收起动画完成前应当持续可见。\n第五行简介文本。';

      await tester.pumpWidget(
        wrapWithTheme(
          StatefulBuilder(
            builder: (context, setState) {
              return SizedBox(
                width: 240,
                child: ExpandableSelectableText(
                  text: longText,
                  maxLines: 3,
                  expanded: expanded,
                  duration: const Duration(milliseconds: 240),
                  onToggle: () => setState(() => expanded = !expanded),
                ),
              );
            },
          ),
        ),
      );

      final selectable = tester.widget<SelectableText>(
        find.byType(SelectableText),
      );
      expect(selectable.scrollPhysics, isA<NeverScrollableScrollPhysics>());
      expect(selectable.maxLines, isNull);
      expect(find.byType(ClipRect), findsNothing);
      expect(find.byType(OverflowBox), findsNothing);

      // Start collapsing
      await tester.tap(find.byType(SelectableText));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Mid-collapse: still clipping with maxLines: null so lines below line 3 don't vanish early
      expect(find.byType(ClipRect), findsOneWidget);
      expect(
        tester.widget<SelectableText>(find.byType(SelectableText)).maxLines,
        isNull,
      );

      await tester.pumpAndSettle();
      expect(
        tester.widget<SelectableText>(find.byType(SelectableText)).maxLines,
        3,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('AnimatedIndexedStack transitions cleanly and preserves state',
        (tester) async {
      var currentIndex = 0;
      await tester.pumpWidget(
        wrapWithTheme(
          StatefulBuilder(
            builder: (context, setState) {
              return Column(
                children: [
                  Expanded(
                    child: AnimatedIndexedStack(
                      index: currentIndex,
                      children: const [
                        Center(child: Text('Tab 0')),
                        Center(child: Text('Tab 1')),
                      ],
                    ),
                  ),
                  M3EButton(
                    onPressed: () => setState(() => currentIndex = 1),
                    child: const Text('Switch Tab'),
                  ),
                ],
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Switch Tab'));
      await tester.pumpAndSettle();
      expect(find.text('Tab 1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('M3EPillTabBar renders custom pill indicator cleanly',
        (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const DefaultTabController(
            length: 2,
            child: Scaffold(
              appBar: PreferredSize(
                preferredSize: Size.fromHeight(56),
                child: Material(
                  child: M3EPillTabBar(
                    padding: EdgeInsets.fromLTRB(12, 0, 12, 8),
                    tabs: [
                      Tab(text: '常规'),
                      Tab(text: '漫画'),
                    ],
                  ),
                ),
              ),
              body: TabBarView(
                children: [
                  Center(child: Text('General')),
                  Center(child: Text('Comic')),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.byType(M3EPillTabBar), findsOneWidget);
      await tester.tap(find.text('漫画'));
      await tester.pumpAndSettle();
      expect(find.text('Comic'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'RecentSearchSection renders breadcrumb chips, delete, and clear-all',
        (tester) async {
      String? tapped;
      String? deleted;
      var cleared = false;

      await tester.pumpWidget(
        wrapWithTheme(
          RecentSearchSection(
            history: const ['鬼灭之刃', '间谍过家家'],
            onTapKeyword: (k) => tapped = k,
            onDeleteKeyword: (k) => deleted = k,
            onClearAll: () => cleared = true,
          ),
        ),
      );

      expect(find.text('最近搜索'), findsOneWidget);
      expect(find.text('清空搜索'), findsOneWidget);
      expect(find.byType(InputChip), findsNWidgets(2));
      expect(find.byIcon(Remix.arrow_right_s_line), findsNothing);

      await tester.tap(find.text('鬼灭之刃'));
      await tester.pump();
      expect(tapped, '鬼灭之刃');

      await tester.tap(find.byIcon(Icons.close_rounded).first);
      await tester.pump();
      expect(deleted, '鬼灭之刃');

      await tester.tap(find.text('清空搜索'));
      await tester.pump();
      expect(cleared, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'PredictiveBackSheetWrapper uses uniform scale without reparenting child',
        (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const PredictiveBackSheetWrapper(
            child: M3EBottomSheet(
              title: Text('Sheet Title'),
              child: Text('Body'),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.byType(M3EBottomSheet), findsOneWidget);
      expect(find.byType(Transform), findsAtLeastNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'ExpandableSelectableText hides hint when short and expands without overshoot',
        (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          SizedBox(
            width: 280,
            child: ExpandableSelectableText(
              text: '简短简介',
              maxLines: 3,
              expanded: false,
              onToggle: () {},
              hintBuilder: (_, isExpanded) => Text(isExpanded ? '收起' : '展开'),
            ),
          ),
        ),
      );
      expect(find.text('简短简介'), findsOneWidget);
      expect(find.text('展开'), findsNothing);
      expect(find.text('收起'), findsNothing);

      var expanded = false;
      const longText = '第一行简介。\n第二行简介。\n第三行简介。\n第四行简介内容用于测试展开动画高度。\n第五行简介内容。';
      await tester.pumpWidget(
        wrapWithTheme(
          StatefulBuilder(
            builder: (context, setState) {
              return SizedBox(
                width: 240,
                child: ExpandableSelectableText(
                  text: longText,
                  maxLines: 3,
                  expanded: expanded,
                  duration: const Duration(milliseconds: 240),
                  onToggle: () => setState(() => expanded = !expanded),
                  hintBuilder: (_, isExpanded) =>
                      Text(isExpanded ? '收起' : '展开'),
                ),
              );
            },
          ),
        ),
      );

      expect(find.text('展开'), findsOneWidget);
      final initialHeight =
          tester.getSize(find.byType(ExpandableSelectableText)).height;

      await tester.tap(find.text('展开'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));
      final nearEndHeight =
          tester.getSize(find.byType(ExpandableSelectableText)).height;

      await tester.pumpAndSettle();
      final settledHeight =
          tester.getSize(find.byType(ExpandableSelectableText)).height;

      expect(find.text('收起'), findsOneWidget);
      expect(settledHeight, greaterThan(initialHeight));
      expect(nearEndHeight, lessThanOrEqualTo(settledHeight + 0.5));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'M3EGetPageRoute uses M3EPredictiveBackPageTransitionsBuilder (bypassing Transition.native)',
        (tester) async {
      await tester.pumpWidget(
        M3EGetMaterialApp(
          theme: M3EThemeBuilder.buildM3ETheme(brightness: Brightness.light),
          customTransition: M3EGetCustomTransition(),
          onGenerateRoute: (settings) => M3EGetPageRoute(
            settings: settings,
            page: () => const Scaffold(body: Text('Root Route')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      Get.to(
        () => const Scaffold(body: Text('Pushed Route')),
        transition: null,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));

      expect(find.text('Pushed Route'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
    });

    test('NovelHorizontalReader.splitText respects firstPageMaxLine vs maxLine',
        () {
      final content = List.generate(12, (i) => '第$i行正文内容测试。').join('\n');
      final pages = NovelHorizontalReader.splitText(
        ComputeParameter(
          content: content,
          fontSize: 16,
          width: 300,
          firstPageMaxLine: 4,
          maxLine: 6,
          lineHeight: 1.5,
          chineseWidth: 16,
          englishWidth: 8,
          symbolWidth: 6,
          spaceWidth: 5,
        ),
      );

      expect(pages.length, greaterThanOrEqualTo(2));
      expect(pages[0].length, 4);
      expect(pages[1].length, 6);
    });

    testWidgets(
        'NovelHorizontalReader renders large bold title on page 1 and small heading on page 2',
        (tester) async {
      final pageController = PageController();
      final longBody = List.generate(80, (i) => '这是用于翻页测试的正文第$i段内容。').join('\n');
      await tester.pumpWidget(
        wrapWithTheme(
          NovelHorizontalReader(
            longBody,
            chapterTitle: '第一章 初遇的清晨',
            headerStyle: const TextStyle(fontSize: 12, color: Colors.grey),
            style: const TextStyle(fontSize: 16, height: 1.5),
            controller: pageController,
            padding: const EdgeInsets.all(16),
          ),
        ),
      );

      // Compute runs asynchronously in initText; wait briefly for pagination
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pumpAndSettle();

      final titleFinder = find.text('第一章 初遇的清晨');
      expect(titleFinder, findsOneWidget);
      final page1Title = tester.widget<Text>(titleFinder);
      expect(page1Title.style?.fontSize, 22);
      expect(page1Title.style?.fontWeight, FontWeight.w700);

      pageController.jumpToPage(1);
      await tester.pumpAndSettle();

      final headerFinder = find.text('第一章 初遇的清晨');
      expect(headerFinder, findsOneWidget);
      final page2Header = tester.widget<Text>(headerFinder);
      expect(page2Header.style?.fontSize, 12);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'M3EGetPageRoute predictive back commit keeps shrunk scale and fades out smoothly without snapping back to 1.0',
        (tester) async {
      final navKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        M3EGetMaterialApp(
          navigatorKey: navKey,
          theme: M3EThemeBuilder.buildM3ETheme(brightness: Brightness.light),
          customTransition: M3EGetCustomTransition(),
          home: const Scaffold(body: Text('Root Page')),
        ),
      );
      await tester.pumpAndSettle();

      navKey.currentState!.push(
        M3EGetPageRoute<void>(
          page: () => const Scaffold(body: Text('Detail Page')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Detail Page'), findsOneWidget);

      Future<void> sendBackGesture(String method, [Map<String, Object?>? args]) {
        return tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          SystemChannels.backGesture.name,
          SystemChannels.backGesture.codec.encodeMethodCall(
            MethodCall(method, args),
          ),
          (_) {},
        );
      }

      await sendBackGesture('startBackGesture', {
        'touchOffset': [8.0, 300.0],
        'progress': 0.0,
        'swipeEdge': 0,
      });
      await sendBackGesture('updateBackGestureProgress', {
        'touchOffset': [120.0, 300.0],
        'progress': 0.5,
        'swipeEdge': 0,
      });
      await tester.pump();

      final midDragScaleTransform = tester.widgetList<Transform>(
        find.ancestor(
          of: find.text('Detail Page'),
          matching: find.byType(Transform),
        ),
      ).firstWhere((t) => t.transform.storage[0] < 0.99);
      expect(midDragScaleTransform.transform.storage[0], closeTo(0.90, 0.01));

      await sendBackGesture('commitBackGesture');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));

      final opacityAfterCommit = tester.widget<Opacity>(
        find.ancestor(
          of: find.text('Detail Page'),
          matching: find.byType(Opacity),
        ).first,
      );
      final scaleTransform16 = tester.widgetList<Transform>(
        find.ancestor(
          of: find.text('Detail Page'),
          matching: find.byType(Transform),
        ),
      ).firstWhere((t) => t.transform.storage[0] < 0.99);
      final scale16 = scaleTransform16.transform.storage[0];
      expect(scale16, lessThan(0.91));
      expect(opacityAfterCommit.opacity, lessThan(1.0));

      await tester.pump(const Duration(milliseconds: 110));
      final opacityMidExit = tester.widget<Opacity>(
        find.ancestor(
          of: find.text('Detail Page'),
          matching: find.byType(Opacity),
        ).first,
      );
      final scaleTransform126 = tester.widgetList<Transform>(
        find.ancestor(
          of: find.text('Detail Page'),
          matching: find.byType(Transform),
        ),
      ).firstWhere((t) => t.transform.storage[0] < 0.99);
      expect(opacityMidExit.opacity, lessThan(0.75));
      expect(scaleTransform126.transform.storage[0], lessThan(scale16));

      await tester.pumpAndSettle();
      expect(find.text('Detail Page'), findsNothing);
      expect(find.text('Root Page'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('M3ERefreshHeader and M3EReaderFooter configure damped non-infinite pull with M3E indicator',
        () {
      const header = M3ERefreshHeader(triggerOffset: 80);
      const footer = M3EReaderFooter(triggerOffset: 80);

      expect(header.clamping, isFalse);
      expect(header.triggerOffset, 80);
      expect(footer.clamping, isFalse);
      expect(footer.infiniteOffset, isNull);
      expect(footer.triggerOffset, 80);
    });

    testWidgets(
        'ReaderPreloadPageView + PhotoView with EasyRefresh.builder pulls header on page 1 (forward and reverse) and footer on last page',
        (tester) async {
      for (final reverse in [false, true]) {
        var refreshCount = 0;
        var loadCount = 0;
        final pageController = PageController();

        await tester.pumpWidget(
          wrapWithTheme(
            SizedBox(
              key: ValueKey('reader_pull_$reverse'),
              width: 400,
              height: 600,
              child: EasyRefresh.builder(
                header: const M3ERefreshHeader(triggerOffset: 80),
                footer: const M3EReaderFooter(triggerOffset: 80),
                refreshOnStart: false,
                onRefresh: () async {
                  refreshCount++;
                },
                onLoad: () async {
                  loadCount++;
                },
                childBuilder: (context, physics) =>
                    PhotoViewGestureDetectorScope(
                  axis: Axis.horizontal,
                  child: ReaderPreloadPageView(
                    controller: pageController,
                    reverse: reverse,
                    physics: physics,
                    itemCount: 2,
                    preloadPagesCount: 2,
                    itemBuilder: (_, i) => PhotoView.customChild(
                      wantKeepAlive: true,
                      initialScale: 1.0,
                      child: Center(child: Text('Page $i')),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final pullHeaderOffset =
            reverse ? const Offset(-260, 0) : const Offset(260, 0);
        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(ReaderPreloadPageView)),
        );
        for (var step = 0; step < 10; step++) {
          await gesture.moveBy(pullHeaderOffset / 10);
          await tester.pump(const Duration(milliseconds: 20));
        }
        await gesture.up();
        await tester.pumpAndSettle();
        expect(refreshCount, 1, reason: 'reverse=$reverse header pull failed');

        pageController.jumpToPage(1);
        await tester.pumpAndSettle();
        final pullFooterOffset =
            reverse ? const Offset(260, 0) : const Offset(-260, 0);
        final gesture2 = await tester.startGesture(
          tester.getCenter(find.byType(ReaderPreloadPageView)),
        );
        for (var step = 0; step < 10; step++) {
          await gesture2.moveBy(pullFooterOffset / 10);
          await tester.pump(const Duration(milliseconds: 20));
        }
        await gesture2.up();
        await tester.pumpAndSettle();
        expect(loadCount, 1, reason: 'reverse=$reverse footer pull failed');

        pageController.dispose();
      }
      expect(tester.takeException(), isNull);
    });

    test('Utils.buildShareText includes title, ID, and URL cleanly', () {
      expect(
        Utils.buildShareText(
          url: 'https://m.zaimanhua.com/pages/comic/detail?id=78439',
          content: '测试漫画',
          id: '78439',
        ),
        '测试漫画\nID: 78439\nhttps://m.zaimanhua.com/pages/comic/detail?id=78439',
      );
      expect(
        Utils.buildShareText(
          url: 'https://m.zaimanhua.com/pages/qing/detail?id=4090',
          content: '测试轻小说',
        ),
        '测试轻小说\nhttps://m.zaimanhua.com/pages/qing/detail?id=4090',
      );
      expect(
        Utils.buildShareText(
          url: 'https://m.zaimanhua.com/pages/qing/detail?id=4090',
          id: '4090',
        ),
        'ID: 4090\nhttps://m.zaimanhua.com/pages/qing/detail?id=4090',
      );
    });

    testWidgets(
        'Utils.share displays 复制ID when id is non-empty and hides it when empty',
        (tester) async {
      await tester.pumpWidget(wrapWithTheme(const SizedBox.shrink()));
      await tester.pumpAndSettle();

      Utils.share(
        'https://m.zaimanhua.com/pages/comic/detail?id=78439',
        content: '测试漫画',
        id: '78439',
      );
      await tester.pumpAndSettle();
      expect(find.text('复制ID'), findsOneWidget);
      expect(find.text('复制链接'), findsOneWidget);
      expect(find.text('复制标题与链接'), findsOneWidget);
      expect(find.text('系统分享'), findsOneWidget);

      Get.back();
      await tester.pumpAndSettle();

      Utils.share(
        'https://m.zaimanhua.com/pages/comic/detail?id=78439',
        content: '测试漫画',
      );
      await tester.pumpAndSettle();
      expect(find.text('复制ID'), findsNothing);
      expect(find.text('复制链接'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('DeepLinkResolver.resolve handles m.zaimanhua.com share links and rejects other hosts',
        () {
      final comicById = DeepLinkResolver.resolve(
        'https://m.zaimanhua.com/pages/comic/detail?id=78439',
      );
      expect(comicById?.type, DeepLinkTargetType.comicById);
      expect(comicById?.id, 78439);

      final comicByPy = DeepLinkResolver.resolve(
        'https://m.zaimanhua.com/pages/comic/info?name=zscwlddergzphjqhycggdmncwlzxezr',
      );
      expect(comicByPy?.type, DeepLinkTargetType.comicByPy);
      expect(comicByPy?.comicPy, 'zscwlddergzphjqhycggdmncwlzxezr');

      final novelById = DeepLinkResolver.resolve(
        'https://m.zaimanhua.com/pages/qing/detail?id=4090',
      );
      expect(novelById?.type, DeepLinkTargetType.novelById);
      expect(novelById?.id, 4090);

      final hashRouted = DeepLinkResolver.resolve(
        'https://m.zaimanhua.com/#/pages/comic/detail?id=59627',
      );
      expect(hashRouted?.type, DeepLinkTargetType.comicById);
      expect(hashRouted?.id, 59627);

      final newsById = DeepLinkResolver.resolve(
        'https://m.zaimanhua.com/pages/news/detail?id=1234',
      );
      expect(newsById?.type, DeepLinkTargetType.newsById);
      expect(newsById?.id, 1234);

      final fallback = DeepLinkResolver.resolve(
        'https://m.zaimanhua.com/pages/user/index',
      );
      expect(fallback?.type, DeepLinkTargetType.webFallback);
      expect(fallback?.url, 'https://m.zaimanhua.com/pages/user/index');

      expect(
        DeepLinkResolver.resolve('https://example.com/pages/comic/detail?id=1'),
        isNull,
      );
    });

    testWidgets(
        'ViewPoints sheet input row avoids overlap and lifts cleanly above IME viewInsets',
        (tester) async {
      final darkTheme = M3EThemeBuilder.buildM3ETheme(
        brightness: Brightness.dark,
        seedColor: M3EThemeBuilder.seedPresets.first.color,
        variant: M3EColorVariant.expressive,
      );
      final colorScheme = darkTheme.colorScheme;
      final viewInsetsBottom = ValueNotifier<double>(0);

      await tester.pumpWidget(
        ValueListenableBuilder<double>(
          valueListenable: viewInsetsBottom,
          builder: (context, bottomInset, _) {
            return mui.MediaQuery(
              data: mui.MediaQueryData(
                size: const Size(411, 914),
                padding: const EdgeInsets.only(top: 24, bottom: 16),
                viewInsets: EdgeInsets.only(bottom: bottomInset),
              ),
              child: wrapWithTheme(
                Builder(
                  builder: (ctx) => Center(
                    child: M3EButton(
                      onPressed: () {
                        showPredictiveM3EModalBottomSheet(
                          context: ctx,
                          constraints: const BoxConstraints(maxWidth: 520),
                          isScrollControlled: true,
                          useSafeArea: true,
                          builder: (sheetCtx) {
                            final ime =
                                mui.MediaQuery.viewInsetsOf(sheetCtx).bottom;
                            final screenH = mui.MediaQuery.sizeOf(sheetCtx).height;
                            final topPad = mui.MediaQuery.paddingOf(sheetCtx).top;
                            final bodyH = (screenH - ime - topPad - 140)
                                .clamp(160.0, screenH * 0.65);
                            return M3EBottomSheet(
                              backgroundColor: colorScheme.surfaceContainerLow,
                              title: const Text('吐槽 (0)'),
                              child: AnimatedPadding(
                                duration: const Duration(milliseconds: 120),
                                padding: EdgeInsets.only(bottom: ime),
                                child: mui.Theme(
                                  data: darkTheme,
                                  child: SizedBox(
                                    height: bodyH,
                                    child: Column(
                                      children: [
                                        const Expanded(child: SizedBox()),
                                        AppStyle.vGap12,
                                        Row(
                                          children: [
                                            Expanded(
                                              child: TextField(
                                                decoration: InputDecoration(
                                                  hintText: '发表吐槽',
                                                  isDense: true,
                                                  filled: true,
                                                  fillColor: colorScheme
                                                      .surfaceContainerHigh,
                                                  border: OutlineInputBorder(
                                                    borderRadius:
                                                        AppStyle.radiusFull,
                                                    borderSide: BorderSide.none,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            AppStyle.hGap8,
                                            M3EButton(
                                              style: M3EButtonStyle.filled,
                                              size: M3EButtonSize.sm,
                                              onPressed: () {},
                                              child: const Text('发布'),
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
                        );
                      },
                      child: const Text('Open Sheet'),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      final fieldRectBefore = tester.getRect(find.byType(TextField));
      final btnRectBefore = tester.getRect(find.widgetWithText(M3EButton, '发布'));
      expect(fieldRectBefore.right, lessThanOrEqualTo(btnRectBefore.left));

      viewInsetsBottom.value = 300;
      await tester.pumpAndSettle();

      final fieldRectAfter = tester.getRect(find.byType(TextField));
      final btnRectAfter = tester.getRect(find.widgetWithText(M3EButton, '发布'));
      expect(fieldRectAfter.right, lessThanOrEqualTo(btnRectAfter.left));
      expect(fieldRectAfter.bottom, lessThanOrEqualTo(914 - 300));
      expect(btnRectAfter.bottom, lessThanOrEqualTo(914 - 300));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'EasyRefresh.builder + Obx updates NovelHorizontalReader style reactively without remounting',
        (tester) async {
      final fontSize = 16.obs;
      final lineSpacing = 1.5.obs;
      final fontFamily = RxnString('FontA');
      final longBody = List.generate(30, (i) => '用于测试字号行距与字体切换立即生效的正文第$i段内容。').join('\n');

      await tester.pumpWidget(
        wrapWithTheme(
          EasyRefresh.builder(
            header: const M3ERefreshHeader(triggerOffset: 80),
            footer: const M3EReaderFooter(triggerOffset: 80),
            refreshOnStart: false,
            onRefresh: () async {},
            onLoad: () async {},
            childBuilder: (context, physics) => Obx(
              () => NovelHorizontalReader(
                longBody,
                chapterTitle: '测试章节',
                physics: physics,
                style: TextStyle(
                  fontFamily: fontFamily.value,
                  fontSize: fontSize.value.toDouble(),
                  height: lineSpacing.value,
                ),
                padding: const EdgeInsets.all(16),
              ),
            ),
          ),
        ),
      );

      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 120));
      });
      await tester.pumpAndSettle();

      final initialState = tester.state(find.byType(NovelHorizontalReader));
      var readerWidget =
          tester.widget<NovelHorizontalReader>(find.byType(NovelHorizontalReader));
      expect(readerWidget.style.fontSize, 16.0);
      expect(readerWidget.style.height, 1.5);
      expect(readerWidget.style.fontFamily, 'FontA');

      fontSize.value = 24;
      lineSpacing.value = 2.2;
      fontFamily.value = 'FontB';
      await tester.pump();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 120));
      });
      await tester.pumpAndSettle();

      final updatedState = tester.state(find.byType(NovelHorizontalReader));
      readerWidget =
          tester.widget<NovelHorizontalReader>(find.byType(NovelHorizontalReader));
      expect(identical(updatedState, initialState), isTrue);
      expect(readerWidget.style.fontSize, 24.0);
      expect(readerWidget.style.height, 2.2);
      expect(readerWidget.style.fontFamily, 'FontB');
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'M3EPredictiveBackPageTransitionsBuilder preserves child state across cancel and commit gestures',
        (tester) async {
      var initCount = 0;

      Future<void> pumpRouteAndVerify() async {
        initCount = 0;
        await tester.pumpWidget(
          M3EGetMaterialApp(
            theme: M3EThemeBuilder.buildM3ETheme(brightness: Brightness.light),
            customTransition: M3EGetCustomTransition(),
            onGenerateRoute: (settings) => M3EGetPageRoute(
              settings: settings,
              page: () => const Scaffold(body: Text('Root Route')),
            ),
          ),
        );
        await tester.pumpAndSettle();

        Get.to(
          () => _InitCounterSpy(onInit: () => initCount++),
          transition: null,
        );
        await tester.pumpAndSettle();
        expect(initCount, 1);
      }

      // Case 1: start -> progress -> cancel -> idle
      await pumpRouteAndVerify();
      final binding = tester.binding;
      Future<void> sendBackGesture(String method, [dynamic arguments]) async {
        await binding.defaultBinaryMessenger.handlePlatformMessage(
          SystemChannels.backGesture.name,
          const StandardMethodCodec().encodeMethodCall(
            MethodCall(method, arguments),
          ),
          (_) {},
        );
      }

      await sendBackGesture('startBackGesture', <String, dynamic>{
        'touchOffset': <double>[10.0, 200.0],
        'progress': 0.0,
        'swipeEdge': 0,
      });
      await tester.pump();
      expect(initCount, 1);

      await sendBackGesture('updateBackGestureProgress', <String, dynamic>{
        'touchOffset': <double>[80.0, 210.0],
        'progress': 0.35,
        'swipeEdge': 0,
      });
      await tester.pump();
      expect(initCount, 1);

      await sendBackGesture('cancelBackGesture');
      await tester.pumpAndSettle();
      expect(find.byType(_InitCounterSpy), findsOneWidget);
      expect(initCount, 1);

      // Case 2: start -> progress -> commit -> popped
      await sendBackGesture('startBackGesture', <String, dynamic>{
        'touchOffset': <double>[10.0, 200.0],
        'progress': 0.0,
        'swipeEdge': 0,
      });
      await tester.pump();

      await sendBackGesture('updateBackGestureProgress', <String, dynamic>{
        'touchOffset': <double>[140.0, 210.0],
        'progress': 0.55,
        'swipeEdge': 0,
      });
      await tester.pump();
      expect(initCount, 1);

      await sendBackGesture('commitBackGesture');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(initCount, 1);

      await tester.pumpAndSettle();
      expect(find.text('Root Route'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('Utils.parseVersion and CommonRequest update payload parsers handle version formats and raw strings', () {
      expect(Utils.parseVersion('2.0.0'), 20000);
      expect(Utils.parseVersion('v2.0.0'), 20000);
      expect(Utils.parseVersion('2.1.3+5'), 20103);

      final parsedMap = CommonRequest.parseVersionJson({
        'version': '2.0.1',
        'version_num': 20001,
        'version_desc': 'Bug fixes',
        'download_url': 'https://github.com/chinaozy/ZAI_M3E/releases',
      });
      expect(parsedMap.version, '2.0.1');
      expect(parsedMap.versionNum, 20001);
      expect(parsedMap.versionDesc, 'Bug fixes');
      expect(parsedMap.downloadUrl, 'https://github.com/chinaozy/ZAI_M3E/releases');

      final parsedString = CommonRequest.parseVersionJson(
        '{"version":"2.0.0","version_num":20000,"version_desc":"Release","download_url":"https://github.com/chinaozy/ZAI_M3E/releases"}',
      );
      expect(parsedString.version, '2.0.0');
      expect(parsedString.versionNum, 20000);

      final parsedRelease = CommonRequest.parseGitHubRelease({
        'tag_name': 'v2.1.0',
        'body': 'Release notes',
        'html_url': 'https://github.com/chinaozy/ZAI_M3E/releases/tag/v2.1.0',
      });
      expect(parsedRelease.version, '2.1.0');
      expect(parsedRelease.versionNum, 20100);
      expect(parsedRelease.versionDesc, 'Release notes');
      expect(
        parsedRelease.downloadUrl,
        'https://github.com/chinaozy/ZAI_M3E/releases/tag/v2.1.0',
      );
    });

    test(
        'M3EPredictiveBackPageTransitionsBuilder clamps vertical swing near edge and accelerates commit exit',
        () {
      const size = Size(400, 800);

      final edgeUp = M3EPredictiveBackPageTransitionsBuilder.computePreviewMetrics(
        size: size,
        progress: 0.0,
        rawDy: 240.0,
        isRightEdge: false,
      );
      final edgeDown =
          M3EPredictiveBackPageTransitionsBuilder.computePreviewMetrics(
        size: size,
        progress: 0.0,
        rawDy: -240.0,
        isRightEdge: true,
      );
      expect(edgeUp.dy, 0.0);
      expect(edgeDown.dy, 0.0);

      final p02 = M3EPredictiveBackPageTransitionsBuilder.computePreviewMetrics(
        size: size,
        progress: 0.2,
        rawDy: 240.0,
        isRightEdge: false,
      );
      final p06 = M3EPredictiveBackPageTransitionsBuilder.computePreviewMetrics(
        size: size,
        progress: 0.6,
        rawDy: 240.0,
        isRightEdge: false,
      );
      final p10 = M3EPredictiveBackPageTransitionsBuilder.computePreviewMetrics(
        size: size,
        progress: 1.0,
        rawDy: 240.0,
        isRightEdge: false,
      );
      expect(p02.dy, greaterThan(0.0));
      expect(p06.dy, greaterThan(p02.dy));
      expect(p10.dy, greaterThan(p06.dy));
      expect(p10.dy, lessThanOrEqualTo((size.height / 20.0) - 8.0));

      final exitStart =
          M3EPredictiveBackPageTransitionsBuilder.computeCommitExitMetrics(
        size: size,
        animationValue: 1.0,
        commitScale: 0.94,
        commitDx: 8.0,
        commitDy: 4.0,
        commitRadius: 19.2,
        commitRightEdge: false,
      );
      final exitEarly =
          M3EPredictiveBackPageTransitionsBuilder.computeCommitExitMetrics(
        size: size,
        animationValue: 0.75,
        commitScale: 0.94,
        commitDx: 8.0,
        commitDy: 4.0,
        commitRadius: 19.2,
        commitRightEdge: false,
      );
      final exitMid =
          M3EPredictiveBackPageTransitionsBuilder.computeCommitExitMetrics(
        size: size,
        animationValue: 0.5,
        commitScale: 0.94,
        commitDx: 8.0,
        commitDy: 4.0,
        commitRadius: 19.2,
        commitRightEdge: false,
      );
      final exitEndLeft =
          M3EPredictiveBackPageTransitionsBuilder.computeCommitExitMetrics(
        size: size,
        animationValue: 0.0,
        commitScale: 0.94,
        commitDx: 8.0,
        commitDy: 4.0,
        commitRadius: 19.2,
        commitRightEdge: false,
      );
      final exitEndRight =
          M3EPredictiveBackPageTransitionsBuilder.computeCommitExitMetrics(
        size: size,
        animationValue: 0.0,
        commitScale: 0.94,
        commitDx: -8.0,
        commitDy: 4.0,
        commitRadius: 19.2,
        commitRightEdge: true,
      );

      expect(exitStart.dx, 8.0);
      expect(exitStart.scale, 0.94);
      expect(exitStart.opacity, 1.0);
      expect(exitEarly.opacity, greaterThan(0.90));

      final firstHalfDelta = exitMid.dx - exitStart.dx;
      final secondHalfDelta = exitEndLeft.dx - exitMid.dx;
      expect(firstHalfDelta, lessThan(secondHalfDelta));
      expect(exitEndLeft.dx - 8.0, closeTo(size.width * 0.16, 1e-6));
      expect(exitEndRight.dx - (-8.0), closeTo(-size.width * 0.16, 1e-6));
      expect(exitEndLeft.opacity, 0.0);
    });

    test(
        'ComicReaderController vertical tail boundary and current index switch cleanly from top-aligned to bottom-aligned pages',
        () {
      final ratios = [0.7, 0.7, 0.4, 0.4, 0.35];
      final tailStart = ComicReaderController.resolveVerticalTailStartIndex(
        pageCount: ratios.length,
        heightRatioOf: (i) => ratios[i],
      );
      expect(tailStart, 2);

      // Short chapter fitting within 1 viewport has no tail bottom-aligned split
      expect(
        ComicReaderController.resolveVerticalTailStartIndex(
          pageCount: 2,
          heightRatioOf: (i) => i == 0 ? 0.5 : 0.3,
        ),
        2,
      );

      // Crossing tail page partially enters viewport before its bottom reaches 1.0 -> stays on page 1
      final beforeTail2Bottom = [
        const ItemPosition(index: 1, itemLeadingEdge: -0.1, itemTrailingEdge: 0.75),
        const ItemPosition(index: 2, itemLeadingEdge: 0.75, itemTrailingEdge: 1.15),
        const ItemPosition(index: 5, itemLeadingEdge: 1.55, itemTrailingEdge: 1.55),
      ];
      expect(
        ComicReaderController.resolveVerticalCurrentIndex(
          positions: beforeTail2Bottom,
          pageCount: ratios.length,
          tailStartIndex: tailStart,
        ),
        1,
      );

      // Tall crossing page occupies viewport alone before its bottom reaches 1.0 -> clamped to tailStart - 1
      final tallTail2 = [
        const ItemPosition(index: 2, itemLeadingEdge: -0.2, itemTrailingEdge: 1.2),
      ];
      expect(
        ComicReaderController.resolveVerticalCurrentIndex(
          positions: tallTail2,
          pageCount: ratios.length,
          tailStartIndex: tailStart,
        ),
        1,
      );

      // Page 2 bottom reaches <= 1.0, page 3 still > 1.0 -> currentIndex == 2
      final atTail2Bottom = [
        const ItemPosition(index: 1, itemLeadingEdge: -0.3, itemTrailingEdge: 0.58),
        const ItemPosition(index: 2, itemLeadingEdge: 0.58, itemTrailingEdge: 0.98),
        const ItemPosition(index: 3, itemLeadingEdge: 0.98, itemTrailingEdge: 1.38),
      ];
      expect(
        ComicReaderController.resolveVerticalCurrentIndex(
          positions: atTail2Bottom,
          pageCount: ratios.length,
          tailStartIndex: tailStart,
        ),
        2,
      );

      // Scrolled to end (viewPoints / 吐槽页 at index 4 bottom aligned at 1.0, sentinel at index 5)
      final atBottomEnd = [
        const ItemPosition(index: 2, itemLeadingEdge: -0.15, itemTrailingEdge: 0.25),
        const ItemPosition(index: 3, itemLeadingEdge: 0.25, itemTrailingEdge: 0.65),
        const ItemPosition(index: 4, itemLeadingEdge: 0.65, itemTrailingEdge: 1.0),
        const ItemPosition(index: 5, itemLeadingEdge: 1.0, itemTrailingEdge: 1.0),
      ];
      expect(
        ComicReaderController.resolveVerticalCurrentIndex(
          positions: atBottomEnd,
          pageCount: ratios.length,
          tailStartIndex: tailStart,
        ),
        4,
      );
    });

    testWidgets(
        'ScrollablePositionedList footer sentinel aligns tail pages (including short 吐槽页) to bottom edge and resolves index accurately',
        (tester) async {
      final itemScrollController = ItemScrollController();
      final itemPositionsListener = ItemPositionsListener.create();
      final heights = <double>[420, 420, 240, 240, 180];
      const viewportHeight = 600.0;
      final tailStart = ComicReaderController.resolveVerticalTailStartIndex(
        pageCount: heights.length,
        heightRatioOf: (i) => heights[i] / viewportHeight,
      );
      expect(tailStart, 2);

      await tester.pumpWidget(
        wrapWithTheme(
          SizedBox(
            width: 400,
            height: viewportHeight,
            child: ScrollablePositionedList.builder(
              itemScrollController: itemScrollController,
              itemPositionsListener: itemPositionsListener,
              itemCount: heights.length + 1,
              itemBuilder: (_, i) {
                if (i == heights.length) {
                  return const SizedBox.shrink();
                }
                return SizedBox(height: heights[i], child: Text('Page $i'));
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Jump to leading page 1 -> top aligned to 0.0
      itemScrollController.jumpTo(index: 1, alignment: 0.0);
      await tester.pump();
      final posAt1 = itemPositionsListener.itemPositions.value;
      final page1Pos = posAt1.firstWhere((p) => p.index == 1);
      expect(page1Pos.itemLeadingEdge, closeTo(0.0, 0.01));
      expect(
        ComicReaderController.resolveVerticalCurrentIndex(
          positions: posAt1,
          pageCount: heights.length,
          tailStartIndex: tailStart,
        ),
        1,
      );

      // Jump to tail page 2 -> bottom aligned to 1.0 via index 3, alignment 1.0
      itemScrollController.jumpTo(index: 3, alignment: 1.0);
      await tester.pump();
      final posAt2 = itemPositionsListener.itemPositions.value;
      final page2Pos = posAt2.firstWhere((p) => p.index == 2);
      expect(page2Pos.itemTrailingEdge, closeTo(1.0, 0.01));
      expect(
        ComicReaderController.resolveVerticalCurrentIndex(
          positions: posAt2,
          pageCount: heights.length,
          tailStartIndex: tailStart,
        ),
        2,
      );

      // Jump to final short 吐槽页 (index 4) -> bottom aligned to 1.0 via sentinel index 5, alignment 1.0
      itemScrollController.jumpTo(index: 5, alignment: 1.0);
      await tester.pump();
      final posAt4 = itemPositionsListener.itemPositions.value;
      final page4Pos = posAt4.firstWhere((p) => p.index == 4);
      expect(page4Pos.itemTrailingEdge, closeTo(1.0, 0.01));
      expect(
        ComicReaderController.resolveVerticalCurrentIndex(
          positions: posAt4,
          pageCount: heights.length,
          tailStartIndex: tailStart,
        ),
        4,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'ComicViewPointsSection empty state shows 吐槽一下 button with icon and latest-chapter indicator',
        (tester) async {
      bool? autoFocusResult;
      await tester.pumpWidget(
        wrapWithTheme(
          SizedBox(
            width: 400,
            height: 700,
            child: ComicViewPointsSection(
              viewPointTexts: const [],
              maxContentHeight: 420,
              shrinkWrap: true,
              onOpenComment: (autoFocus) => autoFocusResult = autoFocus,
              nextChapterTitle: null,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('吐槽一下'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(M3EButton),
          matching: find.byIcon(Remix.chat_smile_2_line),
        ),
        findsOneWidget,
      );
      expect(find.text('查看更多'), findsNothing);
      expect(find.text('已读完最新一话'), findsOneWidget);
      expect(find.byIcon(Remix.checkbox_circle_line), findsOneWidget);

      await tester.tap(find.text('吐槽一下'));
      expect(autoFocusResult, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'ComicViewPointsSection caps overflow at 0.6x screen height and toggles 吐槽一下 vs 查看更多',
        (tester) async {
      bool? autoFocusResult;
      await tester.pumpWidget(
        wrapWithTheme(
          SizedBox(
            width: 360,
            height: 700,
            child: ComicViewPointsSection(
              viewPointTexts: const ['第一条吐槽', '第二条吐槽'],
              maxContentHeight: 420,
              shrinkWrap: true,
              onOpenComment: (autoFocus) => autoFocusResult = autoFocus,
              nextChapterTitle: '第2话',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('吐槽一下'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(M3EButton),
          matching: find.byIcon(Remix.chat_smile_2_line),
        ),
        findsOneWidget,
      );
      expect(find.text('查看更多'), findsNothing);
      await tester.tap(find.text('吐槽一下'));
      expect(autoFocusResult, isTrue);

      final manyTexts = List.generate(40, (i) => '较长的一条漫画吐槽内容示例_$i');
      await tester.pumpWidget(
        wrapWithTheme(
          SizedBox(
            width: 360,
            height: 700,
            child: ComicViewPointsSection(
              viewPointTexts: manyTexts,
              maxContentHeight: 200,
              shrinkWrap: true,
              onOpenComment: (autoFocus) => autoFocusResult = autoFocus,
              nextChapterTitle: '第2话',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final scrollSize =
          tester.getSize(find.byType(SingleChildScrollView).first);
      expect(scrollSize.height, lessThanOrEqualTo(200.0 + 0.5));
      expect(find.text('查看更多'), findsOneWidget);
      expect(find.byIcon(Remix.chat_3_line), findsOneWidget);
      expect(find.text('吐槽一下'), findsNothing);
      await tester.tap(find.text('查看更多'));
      expect(autoFocusResult, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'ComicViewPointsSection shows direction-aware next chapter pill and invokes callback on tap',
        (tester) async {
      for (final entry in <(int, IconData)>[
        (ReaderDirection.kLeftToRight, Remix.arrow_right_line),
        (ReaderDirection.kRightToLeft, Remix.arrow_left_line),
        (ReaderDirection.kUpToDown, Remix.arrow_down_line),
      ]) {
        var tapped = false;
        await tester.pumpWidget(
          wrapWithTheme(
            SizedBox(
              width: 400,
              height: 700,
              child: ComicViewPointsSection(
                viewPointTexts: const ['测试吐槽'],
                maxContentHeight: 420,
                shrinkWrap: true,
                onOpenComment: (_) {},
                nextChapterTitle: '第2话',
                readerDirection: entry.$1,
                onNextChapter: () => tapped = true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('下一话：第2话'), findsOneWidget);
        expect(find.byIcon(entry.$2), findsOneWidget);
        await tester.tap(find.text('下一话：第2话'));
        expect(tapped, isTrue);
      }
      expect(tester.takeException(), isNull);
    });

    test(
        'CommonRequest.runCheckUpdateWithFallbacks prioritizes first healthy source and falls back cleanly',
        () async {
      final vRelease = CommonRequest.parseVersionJson({
        'version': '2.0.2',
        'version_num': 20002,
        'version_desc': 'Release',
        'download_url': 'https://github.com/chinaozy/ZAI_M3E/releases/tag/v2.0.2',
      });
      final vRaw = CommonRequest.parseVersionJson({
        'version': '2.0.1',
        'version_num': 20001,
        'version_desc': 'Raw',
        'download_url': 'https://github.com/chinaozy/ZAI_M3E/releases',
      });

      var calledSecond = false;
      final firstWin = await CommonRequest.runCheckUpdateWithFallbacks([
        () async => vRelease,
        () async {
          calledSecond = true;
          return vRaw;
        },
      ]);
      expect(firstWin.versionNum, 20002);
      expect(calledSecond, isFalse);

      var calledThird = false;
      final fallbackSecond = await CommonRequest.runCheckUpdateWithFallbacks([
        () async => throw Exception('api error'),
        () async => vRaw,
        () async {
          calledThird = true;
          return vRelease;
        },
      ]);
      expect(fallbackSecond.versionNum, 20001);
      expect(calledThird, isFalse);

      final fallbackThird = await CommonRequest.runCheckUpdateWithFallbacks([
        () async => throw Exception('api error'),
        () async => throw Exception('raw error'),
        () async => vRelease,
      ]);
      expect(fallbackThird.versionNum, 20002);

      await expectLater(
        () => CommonRequest.runCheckUpdateWithFallbacks([
          () async => throw Exception('first'),
          () async => throw StateError('final failure'),
        ]),
        throwsA(isA<StateError>()),
      );

      expect(CommonRequest.githubProxyPrefixes, const [
        'https://gh-proxy.com/',
        'https://gh-proxy.org/',
        'https://cdn.gh-proxy.org/',
      ]);
      expect(
        CommonRequest.buildProxiedUrl(
          'https://gh-proxy.com/',
          CommonRequest.githubLatestReleaseUrl,
        ),
        'https://gh-proxy.com/https://api.github.com/repos/chinaozy/ZAI_M3E/releases/latest',
      );
      expect(
        CommonRequest.buildProxiedUrl(
          'https://gh-proxy.org',
          CommonRequest.githubLatestReleaseUrl,
        ),
        'https://gh-proxy.org/https://api.github.com/repos/chinaozy/ZAI_M3E/releases/latest',
      );
    });

    testWidgets(
        'Utils.buildUpdateDialog renders standard Material 3 AlertDialog with icon and actions',
        (tester) async {
      var cancelled = false;
      var updated = false;
      final version = CommonRequest.parseVersionJson({
        'version': '2.0.2',
        'version_num': 20002,
        'version_desc': '1. 修复已知问题\n2. 优化阅读体验',
        'download_url': 'https://github.com/chinaozy/ZAI_M3E/releases/tag/v2.0.2',
      });

      await tester.pumpWidget(
        wrapWithTheme(
          Utils.buildUpdateDialog(
            version,
            onCancel: () => cancelled = true,
            onUpdate: () => updated = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byIcon(Icons.system_update_rounded), findsOneWidget);
      expect(find.text('发现新版本 2.0.2'), findsOneWidget);
      expect(find.text('1. 修复已知问题\n2. 优化阅读体验'), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(find.widgetWithText(TextButton, '取消'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, '更新'), findsOneWidget);

      await tester.tap(find.text('取消'));
      expect(cancelled, isTrue);
      await tester.tap(find.text('更新'));
      expect(updated, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'DialogUtils.showAppDialog opens and closes cleanly inside M3EGetMaterialApp',
        (tester) async {
      Get.reset();
      addTearDown(Get.reset);
      bool? dialogResult;

      await tester.pumpWidget(
        M3EGetMaterialApp(
          theme: M3EThemeBuilder.buildM3ETheme(brightness: Brightness.light),
          localizationsDelegates: mui.GlobalMaterialLocalizations.delegates,
          locale: const Locale('zh', 'CN'),
          supportedLocales: const [Locale('zh', 'CN')],
          home: Scaffold(
            body: Center(
              child: M3EButton(
                onPressed: () async {
                  dialogResult = await DialogUtils.showAlertDialog(
                    '确认执行操作？',
                    title: '提示',
                  );
                },
                child: const Text('打开弹窗'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('打开弹窗'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('提示'), findsOneWidget);
      expect(find.text('确认执行操作？'), findsOneWidget);

      await tester.tap(find.text('确定'));
      await tester.pumpAndSettle();

      expect(dialogResult, isTrue);
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}

class _InitCounterSpy extends StatefulWidget {
  final VoidCallback onInit;
  const _InitCounterSpy({required this.onInit});

  @override
  State<_InitCounterSpy> createState() => _InitCounterSpyState();
}

class _InitCounterSpyState extends State<_InitCounterSpy> {
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('Spy Route')),
    );
  }
}
