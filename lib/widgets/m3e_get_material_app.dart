import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

/// 基于 `package:material_ui/material_ui.dart` 的 GetX 根应用容器。
///
/// 替代直接依赖旧版 `package:flutter/material.dart` 的 `GetMaterialApp`，
/// 保留 GetX 路由注册、页面转场与状态管理能力，同时直接使用 `material_ui` 的
/// `MaterialApp`、`ThemeData`、`AnimatedTheme`、`ScaffoldMessenger` 与本地化体系。
class M3EGetMaterialApp extends StatelessWidget {
  final GlobalKey<NavigatorState>? navigatorKey;
  final GlobalKey<ScaffoldMessengerState>? scaffoldMessengerKey;
  final Widget? home;
  final Map<String, WidgetBuilder>? routes;
  final String? initialRoute;
  final RouteFactory? onGenerateRoute;
  final InitialRouteListFactory? onGenerateInitialRoutes;
  final RouteFactory? onUnknownRoute;
  final List<NavigatorObserver>? navigatorObservers;
  final TransitionBuilder? builder;
  final String title;
  final Color? color;
  final ThemeData? theme;
  final ThemeData? darkTheme;
  final ThemeMode themeMode;
  final Duration themeAnimationDuration;
  final Curve themeAnimationCurve;
  final Locale? locale;
  final Iterable<LocalizationsDelegate<dynamic>>? localizationsDelegates;
  final Iterable<Locale> supportedLocales;
  final bool debugShowCheckedModeBanner;
  final ScrollBehavior? scrollBehavior;
  final CustomTransition? customTransition;
  final Duration? transitionDuration;
  final Transition? defaultTransition;
  final bool? opaqueRoute;
  final bool? popGesture;
  final SmartManagement smartManagement;
  final List<GetPage>? getPages;
  final GetPage? unknownRoute;
  final ValueChanged<Routing?>? routingCallback;
  final bool? enableLog;

  const M3EGetMaterialApp({
    super.key,
    this.navigatorKey,
    this.scaffoldMessengerKey,
    this.home,
    this.routes = const <String, WidgetBuilder>{},
    this.initialRoute,
    this.onGenerateRoute,
    this.onGenerateInitialRoutes,
    this.onUnknownRoute,
    this.navigatorObservers = const <NavigatorObserver>[],
    this.builder,
    this.title = '',
    this.color,
    this.theme,
    this.darkTheme,
    this.themeMode = ThemeMode.system,
    this.themeAnimationDuration = kThemeAnimationDuration,
    this.themeAnimationCurve = Curves.linear,
    this.locale,
    this.localizationsDelegates,
    this.supportedLocales = const <Locale>[Locale('en', 'US')],
    this.debugShowCheckedModeBanner = true,
    this.scrollBehavior,
    this.customTransition,
    this.transitionDuration,
    this.defaultTransition,
    this.opaqueRoute,
    this.popGesture,
    this.smartManagement = SmartManagement.full,
    this.getPages,
    this.unknownRoute,
    this.routingCallback,
    this.enableLog = kDebugMode,
  });

  @override
  Widget build(BuildContext context) {
    return GetBuilder<GetMaterialController>(
      init: Get.rootController,
      initState: (_) {
        if (locale != null) {
          Get.locale = locale;
        }
        Get.customTransition = customTransition;
        if (getPages != null) {
          Get.addPages(getPages!);
        }
        Get.smartManagement = smartManagement;
        Get.config(
          enableLog: enableLog ?? Get.isLogEnable,
          defaultTransition: defaultTransition ?? Get.defaultTransition,
          defaultOpaqueRoute: opaqueRoute ?? Get.isOpaqueRouteDefault,
          defaultPopGesture: popGesture ?? Get.isPopGestureEnable,
          defaultDurationTransition:
              transitionDuration ?? Get.defaultTransitionDuration,
        );
      },
      builder: (ctrl) {
        Get.customTransition = customTransition;
        if (transitionDuration != null &&
            Get.defaultTransitionDuration != transitionDuration) {
          Get.config(defaultDurationTransition: transitionDuration);
        }
        return MaterialApp(
          key: ctrl.unikey,
          navigatorKey: navigatorKey == null
              ? Get.key
              : Get.addKey(navigatorKey!),
          scaffoldMessengerKey: scaffoldMessengerKey,
          home: home,
          routes: routes ?? const <String, WidgetBuilder>{},
          initialRoute: initialRoute,
          onGenerateRoute: getPages != null ? _generator : onGenerateRoute,
          onGenerateInitialRoutes: (getPages == null || home != null)
              ? onGenerateInitialRoutes
              : _initialRoutesGenerate,
          onUnknownRoute: onUnknownRoute,
          navigatorObservers: <NavigatorObserver>[
            GetObserver(routingCallback, Get.routing),
            ...?navigatorObservers,
          ],
          builder: builder,
          title: title,
          color: color,
          theme: theme,
          darkTheme: darkTheme,
          themeMode: themeMode,
          themeAnimationDuration: themeAnimationDuration,
          themeAnimationCurve: themeAnimationCurve,
          locale: Get.locale ?? locale,
          localizationsDelegates: localizationsDelegates,
          supportedLocales: supportedLocales,
          debugShowCheckedModeBanner: debugShowCheckedModeBanner,
          scrollBehavior: scrollBehavior,
        );
      },
    );
  }

  Route<dynamic> _generator(RouteSettings settings) {
    return PageRedirect(
      settings: settings,
      unknownRoute: unknownRoute,
    ).page();
  }

  List<Route<dynamic>> _initialRoutesGenerate(String name) {
    return [
      PageRedirect(
        settings: RouteSettings(name: name),
        unknownRoute: unknownRoute,
      ).page(),
    ];
  }
}
