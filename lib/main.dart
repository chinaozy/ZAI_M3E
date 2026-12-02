import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart' as legacy show ThemeMode;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' as legacy_loc;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_ui/material_ui.dart' as mui;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:windows_single_instance/windows_single_instance.dart';
import 'package:zai_m3e/app/log.dart';
import 'package:zai_m3e/app/m3e_theme.dart';
import 'package:zai_m3e/app/utils.dart';
import 'package:zai_m3e/models/db/comic_download_info.dart';
import 'package:zai_m3e/models/db/comic_history.dart';
import 'package:zai_m3e/models/db/download_status.dart';
import 'package:zai_m3e/models/db/local_favorite.dart';
import 'package:zai_m3e/models/db/novel_download_info.dart';
import 'package:zai_m3e/models/db/novel_history.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/routes/app_pages.dart';
import 'package:zai_m3e/services/app_settings_service.dart';
import 'package:zai_m3e/services/comic_download_service.dart';
import 'package:zai_m3e/services/db_service.dart';
import 'package:zai_m3e/services/local_storage_service.dart';
import 'package:zai_m3e/services/novel_download_service.dart';
import 'package:zai_m3e/services/novel_font_service.dart';
import 'package:zai_m3e/services/user_service.dart';
import 'package:zai_m3e/widgets/predictive_back_widgets.dart';
import 'package:zai_m3e/widgets/status/app_loadding_widget.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isWindows) {
    await WindowsSingleInstance.ensureSingleInstance(
      [],
      "com.chinaozy.zai_m3e",
      onSecondWindow: (args) {
        Log.logPrint(args);
      },
    );
  }
  await Hive.initFlutter();
  //初始化服务
  await initServices();
  //设置状态栏为透明
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemUiOverlayStyle systemUiOverlayStyle = const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
  );
  SystemChrome.setSystemUIOverlayStyle(systemUiOverlayStyle);

  runApp(const DMZJApp());
}

Future initServices() async {
  //包信息
  Utils.packageInfo = await PackageInfo.fromPlatform();
  //本地存储
  Log.d("Init LocalStorage Service");
  await Get.put(LocalStorageService()).init();

  //用户信息
  Log.d("Init User Service");
  Get.put(UserService()).init();

  //注册Hive适配器
  Hive.registerAdapter(ComicHistoryAdapter());
  Hive.registerAdapter(NovelHistoryAdapter());
  Hive.registerAdapter(DownloadStatusAdapter());
  Hive.registerAdapter(ComicDownloadInfoAdapter());
  Hive.registerAdapter(NovelDownloadInfoAdapter());
  Hive.registerAdapter(LocalFavoriteAdapter());
  await Get.put(DBService()).init();

  //初始化设置服务
  await Get.put(NovelFontService()).init();

  Get.put(AppSettingsService());

  //初始化漫画下载服务
  Get.put(ComicDownloadService()).init();
  //初始化小说下载服务
  Get.put(NovelDownloadService()).init();
}

class AppScrollBehavior extends mui.MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();
}

class DMZJApp extends StatelessWidget {
  const DMZJApp({super.key});
  @override
  mui.Widget build(mui.BuildContext context) {
    final settings = Get.find<AppSettingsService>();
    final smartDialogBuilder = FlutterSmartDialog.init(
      loadingBuilder: ((msg) => const AppLoaddingWidget()),
      //字体大小不跟随系统变化
      builder: (context, child) => Obx(
        () => mui.MediaQuery(
          data: AppSettingsService.instance.useSystemFontSize.value
              ? mui.MediaQuery.of(context)
              : mui.MediaQuery.of(context)
                  .copyWith(textScaler: const mui.TextScaler.linear(1.0)),
          child: child!,
        ),
      ),
    );

    return DynamicColorBuilder(
      builder: (mui.ColorScheme? lightDynamic, mui.ColorScheme? darkDynamic) {
        settings.updateSystemColorSchemes(lightDynamic, darkDynamic);
        return Obx(() {
          final mode = legacy.ThemeMode.values[settings.themeMode.value];
          final seedColor = Color(settings.m3eSeedColor.value);
          final variant = M3EThemeBuilder.variantFromIndex(
            settings.m3eColorVariantIndex.value,
          );
          final eInkMode = settings.eInkMode.value;
          final sysLight = settings.effectiveLightSystemScheme;
          final sysDark = settings.effectiveDarkSystemScheme;

          final legacyLight = M3EThemeBuilder.buildLegacyTheme(
            brightness: Brightness.light,
            seedColor: seedColor,
            variant: variant,
            systemColorScheme: sysLight,
            eInkMode: eInkMode,
          );
          final legacyDark = M3EThemeBuilder.buildLegacyTheme(
            brightness: Brightness.dark,
            seedColor: seedColor,
            variant: variant,
            systemColorScheme: sysDark,
            eInkMode: eInkMode,
          );
          final m3eLight = M3EThemeBuilder.buildM3ETheme(
            brightness: Brightness.light,
            seedColor: seedColor,
            variant: variant,
            systemColorScheme: sysLight,
            eInkMode: eInkMode,
          );
          final m3eDark = M3EThemeBuilder.buildM3ETheme(
            brightness: Brightness.dark,
            seedColor: seedColor,
            variant: variant,
            systemColorScheme: sysDark,
            eInkMode: eInkMode,
          );

          return GetMaterialApp(
            title: 'ZAI-M3E',
            customTransition: M3EGetCustomTransition(),
            transitionDuration: eInkMode
                ? Duration.zero
                : const Duration(milliseconds: 260),
            scrollBehavior: AppScrollBehavior(),
            theme: legacyLight,
            darkTheme: legacyDark,
            themeMode: mode,
            initialRoute: AppPages.kIndex,
            localizationsDelegates: [
              ...mui.GlobalMaterialLocalizations.delegates,
              ...legacy_loc.GlobalMaterialLocalizations.delegates,
            ],
            locale: const Locale("zh", "CN"),
            supportedLocales: const [Locale("zh", "CN")],
            getPages: AppPages.routes,
            debugShowCheckedModeBanner: false,
            navigatorObservers: [
              FlutterSmartDialog.observer,
              RootNavigatorObserver(),
            ],
            builder: (ctx, child) {
              final platformBrightness =
                  mui.MediaQuery.platformBrightnessOf(ctx);
              final isDark = mode == legacy.ThemeMode.dark ||
                  (mode == legacy.ThemeMode.system &&
                      platformBrightness == Brightness.dark);
              final built = smartDialogBuilder(ctx, child);
              return mui.AnimatedTheme(
                data: isDark ? m3eDark : m3eLight,
                duration: eInkMode
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                child: mui.ScaffoldMessenger(child: built),
              );
            },
          );
        });
      },
    );
  }
}
