import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/m3e_theme.dart';
import 'package:zai_m3e/models/comic/special_detail_model.dart';
import 'package:zai_m3e/models/comic/special_model.dart';
import 'package:zai_m3e/modules/comic/home/special/comic_special_view.dart';
import 'package:zai_m3e/routes/deep_link_resolver.dart';
import 'package:zai_m3e/widgets/m3e_pill_tab_bar.dart';

void main() {
  group('ComicSpecialDetailModel', () {
    test('parses /api/v1/zt/h5/detail payload and prefers comic_id', () {
      final detail = ComicSpecialDetailModel.fromJson(<String, dynamic>{
        'subject': <String, dynamic>{
          'id': 603,
          'title': '新番漫画专题2026年10月号',
          'short_title': '新番专题2026年10月号',
          'cover':
              'https://images.zaimanhua.com/special_subject/11/4391f122ef8d47a8bb9c21a5e176eb96.jpg',
          'summary': '本期专题收录了2026年10月新番相关的漫画。',
          'bannerCover':
              'https://images.zaimanhua.com/special_subject/16/726bf92500984081b032017c2bf449dd.jpg',
        },
        'comicList': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 17660,
            'comic_id': 60911,
            'recommend_brief': '惊悚,悬疑',
            'recommend_reason': '关于外汇交易的，有点危险（！？）的故事',
            'name': 'FX战士久留美',
            'cover':
                'https://images.zaimanhua.com/webpic/3/fxzsjlm20220107.jpg',
          },
        ],
      });

      expect(detail.title, '新番漫画专题2026年10月号');
      expect(
        detail.mobileHeaderPic,
        'https://images.zaimanhua.com/special_subject/16/726bf92500984081b032017c2bf449dd.jpg',
      );
      expect(detail.description, '本期专题收录了2026年10月新番相关的漫画。');
      expect(detail.pageUrl, 'https://zt.zaimanhua.com/details?id=603');
      expect(detail.comics, hasLength(1));
      expect(detail.comics.first.id, 60911);
      expect(detail.comics.first.name, 'FX战士久留美');
    });
  });

  group('ComicSpecialModel & resolveMonthlySpecialItems', () {
    test('parses H5 and PC payloads and resolves web URLs by tem_id', () {
      final h5Item = ComicSpecialModel.fromH5Json(<String, dynamic>{
        'id': 609,
        'title': '新漫画月刊2026年11月号 每月新漫推荐',
        'short_title': '新漫月刊26年11月号',
        'cover': 'https://images.zaimanhua.com/special_subject/19/a.jpg',
        'create_time': '2026-12-01',
        'page_url': '78011e1e-0a87-4248-85b1-0d30ed741172',
        'redirectUrl': '',
      });
      expect(h5Item.openInApp, isTrue);
      expect(h5Item.createTime, greaterThan(0));

      final pcPageItem = ComicSpecialModel.fromPcJson(<String, dynamic>{
        'id': 196,
        'title': ' 异世界编辑 用新连载拯救世界',
        'short_title': '12月第①期新连载汇总',
        'Summary': '2026年12月第①期新连载汇总',
        'small_cover': 'https://images.zaimanhua.com/small.jpg',
        'big_cover': 'https://images.zaimanhua.com/big.jpg',
        'tem_id': 49,
        'page_url': '',
        'redirectUrl': '',
        'create_time': 1796379046,
      });
      expect(pcPageItem.openInApp, isFalse);
      expect(pcPageItem.title, '异世界编辑 用新连载拯救世界');
      expect(pcPageItem.cover, 'https://images.zaimanhua.com/big.jpg');
      expect(pcPageItem.resolvedWebUrl, 'https://zt.zaimanhua.com/page?id=196');

      final pcPublicItem = ComicSpecialModel.fromPcJson(<String, dynamic>{
        'id': 123,
        'title': '2026马年漫画专题',
        'short_title': '',
        'small_cover': 'https://images.zaimanhua.com/s.jpg',
        'big_cover': '',
        'tem_id': 53,
        'create_time': 1770000000,
      });
      expect(pcPublicItem.cover, 'https://images.zaimanhua.com/s.jpg');
      expect(
          pcPublicItem.resolvedWebUrl, 'https://zt.zaimanhua.com/public?id=123');

      final pcRedirectItem = ComicSpecialModel.fromPcJson(<String, dynamic>{
        'id': 138,
        'title': '再漫画2026春原创漫画征稿季',
        'short_title': '',
        'big_cover': 'https://images.zaimanhua.com/b.jpg',
        'tem_id': 52,
        'redirectUrl': 'https://yuanchuang.zaimanhua.com/2026spring/',
        'create_time': 1770000000,
      });
      expect(
        pcRedirectItem.resolvedWebUrl,
        'https://yuanchuang.zaimanhua.com/2026spring/',
      );

      final pcFallbackItem = ComicSpecialModel.fromPcJson(<String, dynamic>{
        'id': 99,
        'title': '普通专题',
        'short_title': '',
        'big_cover': 'https://images.zaimanhua.com/c.jpg',
        'tem_id': 40,
        'create_time': 1770000000,
      });
      expect(
        pcFallbackItem.resolvedWebUrl,
        'https://zt.zaimanhua.com/details?id=99',
      );
    });

    test(
        'resolveMonthlySpecialItems maps PC cate=38 items to H5 IDs for in-app detail and keeps fallback',
        () {
      final h5Monthly = ComicSpecialModel.fromH5Json(<String, dynamic>{
        'id': 609,
        'title': '新漫画月刊2026年11月号 每月新漫推荐',
        'short_title': '新漫月刊26年11月号',
        'cover': 'https://images.zaimanhua.com/h5.jpg',
        'create_time': '2026-12-01',
      });
      final pcMonthlyMatched = ComicSpecialModel.fromPcJson(<String, dynamic>{
        'id': 194,
        'title': '新漫画月刊2026年11月号 每月新漫推荐',
        'short_title': '新漫月刊26年11月号',
        'Summary': '本期收录范围为2026.10.31~2026.11.30',
        'big_cover': 'https://images.zaimanhua.com/pc_big.jpg',
        'tem_id': 38,
        'create_time': 1796112090,
      });
      final pcMonthlyUnmatched = ComicSpecialModel.fromPcJson(<String, dynamic>{
        'id': 150,
        'title': '未同步旧期月刊',
        'short_title': '未同步',
        'Summary': '旧期',
        'big_cover': 'https://images.zaimanhua.com/pc_old.jpg',
        'tem_id': 38,
        'create_time': 1700000000,
      });

      final titleMap = buildH5TitleIdMap(<ComicSpecialModel>[h5Monthly]);
      final resolved = resolveMonthlySpecialItems(
        pcItems: <ComicSpecialModel>[pcMonthlyMatched, pcMonthlyUnmatched],
        h5TitleToId: titleMap,
      );

      expect(resolved, hasLength(2));
      expect(resolved.first.id, 609);
      expect(resolved.first.openInApp, isTrue);
      expect(resolved.first.cover, 'https://images.zaimanhua.com/pc_big.jpg');
      expect(resolved.first.summary, '本期收录范围为2026.10.31~2026.11.30');

      expect(resolved.last.id, 150);
      expect(resolved.last.openInApp, isFalse);
      expect(resolved.last.resolvedWebUrl, 'https://zt.zaimanhua.com/details?id=150');
    });
  });

  group('DeepLinkResolver.resolveInAppDetail', () {
    test('resolves mobile and web comic/novel detail links and ignores others',
        () {
      final mobileComic = DeepLinkResolver.resolveInAppDetail(
        'https://m.zaimanhua.com/pages/comic/detail?id=60911',
      );
      expect(mobileComic?.type, DeepLinkTargetType.comicById);
      expect(mobileComic?.id, 60911);

      final mobileNovel = DeepLinkResolver.resolveInAppDetail(
        'https://m.zaimanhua.com/pages/qing/detail?id=4090',
      );
      expect(mobileNovel?.type, DeepLinkTargetType.novelById);
      expect(mobileNovel?.id, 4090);

      final webComicWithSlug = DeepLinkResolver.resolveInAppDetail(
        'https://manhua.zaimanhua.com/detail/60911/fxzhanshijiuliumei',
      );
      expect(webComicWithSlug?.type, DeepLinkTargetType.comicById);
      expect(webComicWithSlug?.id, 60911);

      final webComicDetails = DeepLinkResolver.resolveInAppDetail(
        'https://manhua.zaimanhua.com/details/60911',
      );
      expect(webComicDetails?.type, DeepLinkTargetType.comicById);
      expect(webComicDetails?.id, 60911);

      final webComicInfoPy = DeepLinkResolver.resolveInAppDetail(
        'https://manhua.zaimanhua.com/info/fxzhanshijiuliumei.html',
      );
      expect(webComicInfoPy?.type, DeepLinkTargetType.comicByPy);
      expect(webComicInfoPy?.comicPy, 'fxzhanshijiuliumei');

      final webNovel = DeepLinkResolver.resolveInAppDetail(
        'https://xs.zaimanhua.com/detail/4090',
      );
      expect(webNovel?.type, DeepLinkTargetType.novelById);
      expect(webNovel?.id, 4090);

      final qxsNovel = DeepLinkResolver.resolveInAppDetail(
        'https://qxs.zaimanhua.com/details/4090',
      );
      expect(qxsNovel?.type, DeepLinkTargetType.novelById);
      expect(qxsNovel?.id, 4090);

      expect(
        DeepLinkResolver.resolveInAppDetail(
          'https://zt.zaimanhua.com/page?id=196',
        ),
        isNull,
      );
      expect(
        DeepLinkResolver.resolveInAppDetail(
          'https://example.com/detail/123',
        ),
        isNull,
      );
    });
  });

  testWidgets(
      'M3EPillTabBar stretches all 4 special category tabs to full width when isScrollable is false',
      (tester) async {
    final theme = M3EThemeBuilder.buildM3ETheme(
      brightness: Brightness.light,
      seedColor: M3EThemeBuilder.seedPresets.first.color,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: DefaultTabController(
          length: 4,
          child: Scaffold(
            body: Column(
              children: [
                M3EPillTabBar(
                  isScrollable: false,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                  height: 44,
                  tabs: ComicSpecialCategory.values
                      .map(
                        (category) => Tab(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(category.label, maxLines: 1),
                          ),
                        ),
                      )
                      .toList(),
                ),
                const Expanded(
                  child: TabBarView(
                    children: [
                      Center(child: Text('Tab0')),
                      Center(child: Text('Tab1')),
                      Center(child: Text('Tab2')),
                      Center(child: Text('Tab3')),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('火热专题'), findsOneWidget);
    expect(find.text('新漫画月刊'), findsOneWidget);
    expect(find.text('异世界编辑'), findsOneWidget);
    expect(find.text('其他专题'), findsOneWidget);

    final tabBarWidth = tester.getSize(find.byType(TabBar)).width;
    expect(tabBarWidth, closeTo(800 - 24, 1.0));

    await tester.tap(find.text('异世界编辑'));
    await tester.pumpAndSettle();
    expect(find.text('Tab2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'NestedTabLeftEdgeSwipeBridge switches outer tab when swiping left-to-right at inner tab 0, without interfering on inner tab > 0',
      (tester) async {
    final outerController = TabController(
      length: 2,
      initialIndex: 1,
      vsync: const TestVSync(),
    );
    final innerController = TabController(
      length: 2,
      initialIndex: 0,
      vsync: const TestVSync(),
    );
    addTearDown(outerController.dispose);
    addTearDown(innerController.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TabBarView(
            controller: outerController,
            children: [
              const Center(child: Text('排行页')),
              NestedTabLeftEdgeSwipeBridge(
                tabController: innerController,
                onLeftEdgeSwipe: () {
                  if (outerController.index > 0) {
                    outerController.animateTo(outerController.index - 1);
                  }
                },
                child: TabBarView(
                  controller: innerController,
                  children: const [
                    Center(child: Text('火热专题列表')),
                    Center(child: Text('新漫画月刊列表')),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    expect(outerController.index, 1);
    expect(innerController.index, 0);

    await tester.drag(find.text('火热专题列表'), const Offset(250, 0));
    await tester.pumpAndSettle();
    expect(outerController.index, 0);

    outerController.animateTo(1);
    innerController.animateTo(1);
    await tester.pumpAndSettle();
    expect(outerController.index, 1);
    expect(innerController.index, 1);

    await tester.drag(find.text('新漫画月刊列表'), const Offset(500, 0));
    await tester.pumpAndSettle();
    expect(innerController.index, 0);
    expect(outerController.index, 1);
    expect(tester.takeException(), isNull);
  });
}
