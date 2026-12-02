import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/main.dart' as app;
import 'package:zai_m3e/modules/user/subscribe/user_subscribe_pgae.dart';
import 'package:zai_m3e/modules/user/user_home_page.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/services/app_settings_service.dart';
import 'package:zai_m3e/services/user_service.dart';

Future<void> pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 15),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 250));
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
}

Future<void> pumpFrames(WidgetTester tester, {int count = 6}) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('M3E full navigation, theme sheet, settings, and search acceptance',
      (tester) async {
    final errors = <FlutterErrorDetails>[];
    final prevOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      errors.add(details);
      prevOnError?.call(details);
    };

    try {
      app.main();
      await pumpUntilFound(
        tester,
        find.byType(NavigationBar),
      );
      await pumpFrames(tester, count: 8);

      // Handle first-launch statement dialog (opened async by IndexController.onInit)
      final agreeFinder = find.text('已阅读并同意');
      await pumpUntilFound(
        tester,
        agreeFinder,
        timeout: const Duration(seconds: 4),
      );
      if (agreeFinder.evaluate().isNotEmpty) {
        await tester.tap(agreeFinder.first);
        await pumpFrames(tester, count: 6);
      }

      // 1. Verify NavigationBar & comic sub-tabs
      expect(find.byType(NavigationBar), findsOneWidget);
      for (final tabLabel in ['更新', '分类', '排行', '推荐']) {
        final tab = find.text(tabLabel);
        expect(tab, findsAtLeastNWidgets(1));
        await tester.tap(tab.first);
        await pumpFrames(tester, count: 5);
      }

      // 2. Open Comic Search page & navigate back via AppNavigator.closePage()
      final searchBtn = find.byTooltip('搜索漫画');
      expect(searchBtn, findsOneWidget);
      await tester.tap(searchBtn);
      await pumpFrames(tester, count: 6);
      expect(find.byType(TextField), findsAtLeastNWidgets(1));
      AppNavigator.closePage();
      await pumpFrames(tester, count: 10);

      // 3. Switch bottom destinations via NavigationBar: 资讯 -> 轻小说 -> 我的订阅 -> 我的
      for (final dest in ['资讯', '轻小说', '我的订阅', '我的']) {
        final navTarget = find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(dest),
        );
        expect(navTarget, findsOneWidget);
        await tester.tap(navTarget);
        await pumpFrames(tester, count: 8);
        if (dest == '我的订阅') {
          expect(find.byType(UserSubscribePage), findsOneWidget);
          if (UserService.instance.logined.value) {
            expect(find.text('漫画'), findsAtLeastNWidgets(1));
            expect(find.text('小说'), findsAtLeastNWidgets(1));
          } else {
            expect(find.text('登录后查看我的订阅'), findsOneWidget);
          }
        }
      }

      // 4. Open M3E Theme BottomSheet from User Home & switch theme
      final userScrollable = find.descendant(
        of: find.byType(UserHomePage),
        matching: find.byType(Scrollable),
      );
      final themeTile = find.text('外观与 M3E 主题');
      await tester.scrollUntilVisible(
        themeTile,
        200,
        scrollable: userScrollable,
      );
      await pumpFrames(tester, count: 3);
      await tester.tap(themeTile.first);
      await pumpUntilFound(tester, find.byType(M3EBottomSheet));
      await pumpFrames(tester, count: 5);
      expect(find.byType(M3EBottomSheet), findsOneWidget);

      await tester.tap(find.text('深色').first);
      await pumpFrames(tester, count: 5);
      expect(AppSettingsService.instance.themeMode.value, 2);

      // Close sheet cleanly via Navigator pop
      Navigator.of(tester.element(find.byType(M3EBottomSheet))).pop();
      await pumpFrames(tester, count: 8);

      // 5. Open Settings and cycle through all 4 tabs
      final settingsTile = find.text('更多设置');
      await tester.scrollUntilVisible(
        settingsTile,
        200,
        scrollable: userScrollable,
      );
      await pumpFrames(tester, count: 3);
      await tester.tap(settingsTile.first);
      await pumpUntilFound(tester, find.text('设置'));
      await pumpFrames(tester, count: 6);

      for (final sTab in ['漫画', '小说', '下载', '常规']) {
        await tester.tap(find.text(sTab).first);
        await pumpFrames(tester, count: 4);
      }

      AppNavigator.closePage();
      await pumpFrames(tester, count: 8);

      // Reset theme back to light mode (1) so state is predictable
      AppSettingsService.instance.setTheme(1);
      await pumpFrames(tester, count: 4);

      expect(errors, isEmpty, reason: 'Unexpected Flutter errors: $errors');
    } finally {
      FlutterError.onError = prevOnError;
    }
  });
}
