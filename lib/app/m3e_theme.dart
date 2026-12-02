import 'package:flutter/material.dart' as legacy
    show
        ThemeData,
        ColorScheme,
        AppBarTheme,
        DialogThemeData,
        TabBarThemeData,
        CardThemeData,
        NoSplash,
        InkSparkle,
        IconThemeData,
        PageTransitionsTheme,
        FadeUpwardsPageTransitionsBuilder,
        ZoomPageTransitionsBuilder;
import 'package:flutter/services.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_ui/material_ui.dart' as mui;
import 'package:zai_m3e/widgets/predictive_back_widgets.dart';

/// M3E 预设种子色
class M3ESeedPreset {
  final String name;
  final int colorValue;
  final Shapes shape;

  const M3ESeedPreset({
    required this.name,
    required this.colorValue,
    required this.shape,
  });

  Color get color => Color(colorValue);
}

/// M3E 主题与双端桥接构建器
///
/// 统一由 [M3EColorScheme] (AOSP ColorSpec2026) 与 [M3ETypography.emphasized]
/// 生成 `material_ui` 主题（供 `m3e_core` 与迁移后的页面使用），并 1:1 镜像生成
/// legacy `flutter/material.dart` 的 [legacy.ThemeData]（供 `GetMaterialApp`
/// 及尚未使用 `material_ui` 的第三方包使用），确保全应用色彩、表面层级与排版完全一致。
class M3EThemeBuilder {
  M3EThemeBuilder._();

  static const int defaultSeedColorValue = 0xFF1A73E8;

  static const List<M3ESeedPreset> seedPresets = [
    M3ESeedPreset(
      name: '晴空蓝',
      colorValue: 0xFF1A73E8,
      shape: Shapes.c9SidedCookie,
    ),
    M3ESeedPreset(
      name: '樱花粉',
      colorValue: 0xFFD81B60,
      shape: Shapes.heart,
    ),
    M3ESeedPreset(
      name: '抹茶绿',
      colorValue: 0xFF2E7D32,
      shape: Shapes.l4LeafClover,
    ),
    M3ESeedPreset(
      name: '琥珀橙',
      colorValue: 0xFFEF6C00,
      shape: Shapes.verySunny,
    ),
    M3ESeedPreset(
      name: '鸢尾紫',
      colorValue: 0xFF5E35B1,
      shape: Shapes.gem,
    ),
    M3ESeedPreset(
      name: '青瓷碧',
      colorValue: 0xFF00838F,
      shape: Shapes.softBurst,
    ),
  ];

  static const List<M3EColorVariant> supportedVariants = [
    M3EColorVariant.expressive,
    M3EColorVariant.tonalSpot,
    M3EColorVariant.vibrant,
    M3EColorVariant.fidelity,
    M3EColorVariant.neutral,
  ];

  static String variantLabel(M3EColorVariant variant) {
    switch (variant) {
      case M3EColorVariant.expressive:
        return '表达力 (Expressive)';
      case M3EColorVariant.tonalSpot:
        return '色调点 (Tonal)';
      case M3EColorVariant.vibrant:
        return '鲜艳 (Vibrant)';
      case M3EColorVariant.fidelity:
        return '高保真 (Fidelity)';
      case M3EColorVariant.neutral:
        return '静谧 (Neutral)';
      case M3EColorVariant.monochrome:
        return '单色 (Mono)';
      case M3EColorVariant.rainbow:
        return '彩虹 (Rainbow)';
      case M3EColorVariant.fruitSalad:
        return '果盘 (FruitSalad)';
    }
  }

  static M3EColorVariant variantFromIndex(int index) {
    if (index < 0 || index >= supportedVariants.length) {
      return M3EColorVariant.expressive;
    }
    return supportedVariants[index];
  }

  /// 生成 M3E [mui.ColorScheme]
  static mui.ColorScheme buildColorScheme({
    required Brightness brightness,
    required Color seedColor,
    required M3EColorVariant variant,
    mui.ColorScheme? systemColorScheme,
    bool eInkMode = false,
  }) {
    final effectiveVariant = eInkMode ? M3EColorVariant.monochrome : variant;
    final effectiveSeed =
        (systemColorScheme != null) ? systemColorScheme.primary : seedColor;

    final scheme = M3EColorScheme.generate(
      seedColor: effectiveSeed,
      brightness: brightness,
      variant: effectiveVariant,
      contrastLevel: eInkMode ? 0.8 : 0.0,
      systemColorScheme: eInkMode ? null : systemColorScheme,
    );

    if (!eInkMode) {
      return scheme;
    }

    if (brightness == Brightness.light) {
      return scheme.copyWith(
        surface: Colors.white,
        surfaceContainerLowest: Colors.white,
        surfaceContainerLow: Colors.white,
        surfaceContainer: const Color(0xFFF5F5F5),
        surfaceContainerHigh: const Color(0xFFEEEEEE),
        surfaceContainerHighest: const Color(0xFFE0E0E0),
        onSurface: Colors.black,
        outline: Colors.black87,
        outlineVariant: Colors.black26,
      );
    }
    return scheme.copyWith(
      surface: Colors.black,
      surfaceContainerLowest: Colors.black,
      surfaceContainerLow: const Color(0xFF121212),
      surfaceContainer: const Color(0xFF1A1A1A),
      surfaceContainerHigh: const Color(0xFF242424),
      surfaceContainerHighest: const Color(0xFF303030),
      onSurface: Colors.white,
      outline: Colors.white70,
      outlineVariant: Colors.white30,
    );
  }

  /// 构建 `material_ui` M3E 主题
  static mui.ThemeData buildM3ETheme({
    required Brightness brightness,
    Color seedColor = const Color(defaultSeedColorValue),
    M3EColorVariant variant = M3EColorVariant.expressive,
    mui.ColorScheme? systemColorScheme,
    bool eInkMode = false,
  }) {
    final colorScheme = buildColorScheme(
      brightness: brightness,
      seedColor: seedColor,
      variant: variant,
      systemColorScheme: systemColorScheme,
      eInkMode: eInkMode,
    );

    final baseTheme = mui.ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
    );

    final textTheme = M3ETypography.emphasized(baseTheme.textTheme).apply(
      bodyColor: colorScheme.onSurface,
      displayColor: colorScheme.onSurface,
    );

    final isDark = brightness == Brightness.dark;
    final overlayStyle = (isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark)
        .copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    );

    return baseTheme.copyWith(
      colorScheme: colorScheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: colorScheme.surface,
      cardColor: colorScheme.surfaceContainerLow,
      dividerColor: colorScheme.outlineVariant.withValues(alpha: 0.45),
      splashFactory: eInkMode
          ? mui.NoSplash.splashFactory
          : mui.InkSparkle.splashFactory,
      appBarTheme: mui.AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: eInkMode ? 0 : 2,
        backgroundColor: colorScheme.surface,
        surfaceTintColor: colorScheme.surfaceTint,
        foregroundColor: colorScheme.onSurface,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: mui.IconThemeData(color: colorScheme.onSurface),
        systemOverlayStyle: overlayStyle,
      ),
      navigationBarTheme: mui.NavigationBarThemeData(
        height: 74,
        elevation: 0,
        backgroundColor: colorScheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colorScheme.secondaryContainer,
        indicatorShape: const StadiumBorder(),
        labelBehavior: mui.NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return mui.IconThemeData(
            size: 24,
            color: selected
                ? colorScheme.onSecondaryContainer
                : colorScheme.onSurfaceVariant,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelMedium?.copyWith(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? colorScheme.onSurface
                : colorScheme.onSurfaceVariant,
          );
        }),
      ),
      navigationRailTheme: mui.NavigationRailThemeData(
        elevation: 0,
        backgroundColor: colorScheme.surfaceContainerLow,
        useIndicator: true,
        indicatorColor: colorScheme.secondaryContainer,
        indicatorShape: const StadiumBorder(),
        selectedIconTheme: mui.IconThemeData(
          color: colorScheme.onSecondaryContainer,
          size: 24,
        ),
        unselectedIconTheme: mui.IconThemeData(
          color: colorScheme.onSurfaceVariant,
          size: 24,
        ),
        selectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
        ),
      ),
      cardTheme: mui.CardThemeData(
        elevation: 0,
        color: colorScheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: eInkMode
              ? BorderSide(color: colorScheme.outlineVariant)
              : BorderSide.none,
        ),
      ),
      dialogTheme: mui.DialogThemeData(
        elevation: eInkMode ? 0 : 3,
        backgroundColor: colorScheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: eInkMode
              ? BorderSide(color: colorScheme.outlineVariant)
              : BorderSide.none,
        ),
        titleTextStyle: textTheme.headlineSmall?.copyWith(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      bottomSheetTheme: mui.BottomSheetThemeData(
        backgroundColor: colorScheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        showDragHandle: true,
        dragHandleColor: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
      ),
      tabBarTheme: mui.TabBarThemeData(
        dividerColor: Colors.transparent,
        indicatorColor: colorScheme.primary,
        labelColor: colorScheme.primary,
        unselectedLabelColor: colorScheme.onSurfaceVariant,
        labelStyle: textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w500,
        ),
      ),
      chipTheme: mui.ChipThemeData(
        backgroundColor: colorScheme.surfaceContainerHigh,
        selectedColor: colorScheme.secondaryContainer,
        labelStyle: textTheme.labelLarge?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
        secondaryLabelStyle: textTheme.labelLarge?.copyWith(
          color: colorScheme.onSecondaryContainer,
        ),
        side: BorderSide.none,
        shape: const StadiumBorder(),
      ),
      inputDecorationTheme: mui.InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHigh,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: eInkMode
              ? BorderSide(color: colorScheme.outlineVariant)
              : BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      dividerTheme: mui.DividerThemeData(
        color: colorScheme.outlineVariant.withValues(alpha: 0.45),
        thickness: 1,
        space: 1,
      ),
      listTileTheme: mui.ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        iconColor: colorScheme.onSurfaceVariant,
        textColor: colorScheme.onSurface,
      ),
      switchTheme: mui.SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.onPrimary;
          }
          return colorScheme.outline;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.primary;
          }
          return colorScheme.surfaceContainerHighest;
        }),
      ),
      pageTransitionsTheme: mui.PageTransitionsTheme(
        builders: {
          ...const mui.PageTransitionsTheme().builders,
          TargetPlatform.android: eInkMode
              ? const mui.FadeUpwardsPageTransitionsBuilder()
              : const M3EPredictiveBackPageTransitionsBuilder(),
          TargetPlatform.linux: const mui.ZoomPageTransitionsBuilder(),
          TargetPlatform.windows: const mui.ZoomPageTransitionsBuilder(),
        },
      ),
      extensions: [
        M3EBottomSheetThemeData(
          style: M3EBottomSheetStyle(
            backgroundColor: colorScheme.surfaceContainerLow,
            surfaceTintColor: Colors.transparent,
            borderRadius: 28.0,
            dragHandleColor:
                colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
            motion: eInkMode
                ? const M3EMotion.custom(stiffness: 10000, damping: 1.0)
                : M3EMotion.expressiveSpatialDefault,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          ),
        ),
      ],
    );
  }

  /// 构建 1:1 镜像的 legacy `flutter/material.dart` 主题，供 GetMaterialApp 与三方包使用
  static legacy.ThemeData buildLegacyTheme({
    required Brightness brightness,
    Color seedColor = const Color(defaultSeedColorValue),
    M3EColorVariant variant = M3EColorVariant.expressive,
    mui.ColorScheme? systemColorScheme,
    bool eInkMode = false,
  }) {
    final muiScheme = buildColorScheme(
      brightness: brightness,
      seedColor: seedColor,
      variant: variant,
      systemColorScheme: systemColorScheme,
      eInkMode: eInkMode,
    );

    final legacyScheme = legacy.ColorScheme(
      brightness: muiScheme.brightness,
      primary: muiScheme.primary,
      onPrimary: muiScheme.onPrimary,
      primaryContainer: muiScheme.primaryContainer,
      onPrimaryContainer: muiScheme.onPrimaryContainer,
      primaryFixed: muiScheme.primaryFixed,
      primaryFixedDim: muiScheme.primaryFixedDim,
      onPrimaryFixed: muiScheme.onPrimaryFixed,
      onPrimaryFixedVariant: muiScheme.onPrimaryFixedVariant,
      secondary: muiScheme.secondary,
      onSecondary: muiScheme.onSecondary,
      secondaryContainer: muiScheme.secondaryContainer,
      onSecondaryContainer: muiScheme.onSecondaryContainer,
      secondaryFixed: muiScheme.secondaryFixed,
      secondaryFixedDim: muiScheme.secondaryFixedDim,
      onSecondaryFixed: muiScheme.onSecondaryFixed,
      onSecondaryFixedVariant: muiScheme.onSecondaryFixedVariant,
      tertiary: muiScheme.tertiary,
      onTertiary: muiScheme.onTertiary,
      tertiaryContainer: muiScheme.tertiaryContainer,
      onTertiaryContainer: muiScheme.onTertiaryContainer,
      tertiaryFixed: muiScheme.tertiaryFixed,
      tertiaryFixedDim: muiScheme.tertiaryFixedDim,
      onTertiaryFixed: muiScheme.onTertiaryFixed,
      onTertiaryFixedVariant: muiScheme.onTertiaryFixedVariant,
      error: muiScheme.error,
      onError: muiScheme.onError,
      errorContainer: muiScheme.errorContainer,
      onErrorContainer: muiScheme.onErrorContainer,
      surface: muiScheme.surface,
      onSurface: muiScheme.onSurface,
      surfaceDim: muiScheme.surfaceDim,
      surfaceBright: muiScheme.surfaceBright,
      surfaceContainerLowest: muiScheme.surfaceContainerLowest,
      surfaceContainerLow: muiScheme.surfaceContainerLow,
      surfaceContainer: muiScheme.surfaceContainer,
      surfaceContainerHigh: muiScheme.surfaceContainerHigh,
      surfaceContainerHighest: muiScheme.surfaceContainerHighest,
      onSurfaceVariant: muiScheme.onSurfaceVariant,
      outline: muiScheme.outline,
      outlineVariant: muiScheme.outlineVariant,
      shadow: muiScheme.shadow,
      scrim: muiScheme.scrim,
      inverseSurface: muiScheme.inverseSurface,
      onInverseSurface: muiScheme.onInverseSurface,
      inversePrimary: muiScheme.inversePrimary,
      surfaceTint: muiScheme.surfaceTint,
    );

    final base = legacy.ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: legacyScheme,
    );

    final isDark = brightness == Brightness.dark;
    final overlayStyle = (isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark)
        .copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    );

    return base.copyWith(
      colorScheme: legacyScheme,
      scaffoldBackgroundColor: legacyScheme.surface,
      cardColor: legacyScheme.surfaceContainerLow,
      dividerColor: legacyScheme.outlineVariant.withValues(alpha: 0.45),
      splashFactory: eInkMode
          ? legacy.NoSplash.splashFactory
          : legacy.InkSparkle.splashFactory,
      appBarTheme: legacy.AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: eInkMode ? 0 : 2,
        backgroundColor: legacyScheme.surface,
        surfaceTintColor: legacyScheme.surfaceTint,
        foregroundColor: legacyScheme.onSurface,
        centerTitle: false,
        titleTextStyle: base.textTheme.titleLarge?.copyWith(
          color: legacyScheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: legacy.IconThemeData(color: legacyScheme.onSurface),
        systemOverlayStyle: overlayStyle,
      ),
      dialogTheme: legacy.DialogThemeData(
        elevation: eInkMode ? 0 : 3,
        backgroundColor: legacyScheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
      ),
      tabBarTheme: legacy.TabBarThemeData(
        dividerColor: Colors.transparent,
        indicatorColor: legacyScheme.primary,
        labelColor: legacyScheme.primary,
        unselectedLabelColor: legacyScheme.onSurfaceVariant,
      ),
      cardTheme: legacy.CardThemeData(
        elevation: 0,
        color: legacyScheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      pageTransitionsTheme: legacy.PageTransitionsTheme(
        builders: {
          ...const legacy.PageTransitionsTheme().builders,
          TargetPlatform.android: eInkMode
              ? const legacy.FadeUpwardsPageTransitionsBuilder()
              : const LegacyM3EPredictiveBackPageTransitionsBuilder(),
          TargetPlatform.linux: const legacy.ZoomPageTransitionsBuilder(),
          TargetPlatform.windows: const legacy.ZoomPageTransitionsBuilder(),
        },
      ),
    );
  }
}
