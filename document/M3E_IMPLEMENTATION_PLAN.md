# ZAI-X Material 3 Expressive (M3E) 外观改造实施计划与 AVD 验收方案

## 1. 背景与目标

在当前 `zaimanhua` 分支（`542b4d6`）基础上新建独立分支 `feat/m3e-ui`，引入 [`m3e_core`](https://pub.dev/packages/m3e_core)（`^1.1.6`）、`material_ui`（`^1.12.0`）与 `dynamic_color`，为 ZAI-X 漫画阅读器（涵盖漫画、轻小说、资讯、个人中心、下载管理、搜索、详情页、阅读器与设置页）实现全量 **Material 3 Expressive (M3E)** 外观重构，尽可能贴近 Google 官方 M3E 设计标准：

- **色彩系统**：采用 AOSP ColorSpec2026（`M3EColorScheme`）+ Android 12+ 动态取色（`DynamicColorBuilder`）+ 多套预设种子色与风格切换（`expressive` / `tonalSpot` / `vibrant` / `fidelity` / `neutral`）。
- **排版层级**：采用 `M3ETypography.emphasized`（提升字重与 `opsz` 光学尺寸），全站使用 `textTheme` 与 `onSurface` / `onSurfaceVariant` 语义色。
- **形状语言**：Banner `24dp`、卡片 `16dp`、封面 `12dp`、分段列表 `outer: 24dp / inner: 4dp / gap: 3dp`、BottomSheet/Dialog `28dp`、搜索框全胶囊，并在头像/状态徽章中使用 `M3EContainer` 异形多边形容器（如 `Shapes.cookie9Sided`、`Shapes.softBurst`）。
- **物理动效与触感**：基于 `motor` 弹簧物理的底部弹窗、按钮邻近挤压、胶囊指示器与 `M3ESeekbar`；同时完整保留 **E-Ink 电子墨水屏模式**（自动关闭弹簧过冲与波浪动画，保留高对比度描边）。

---

## 2. 架构设计：`material_ui` 与 GetX 双主题桥接

由于本地环境为 **Flutter 3.50.1 / Dart 3.14.0**：
- `m3e_core: ^1.1.6` 基于 Flutter 3.47+ 解耦后的独立 `package:material_ui/material_ui.dart`；
- `get: ^4.7.3`（`GetMaterialApp`、`Get.dialog`）与部分三方包仍依赖 `package:flutter/material.dart`。

因此通过 `lib/app/m3e_theme.dart` 中的 `M3EThemeBuilder` 统一由 `M3EColorScheme` 与 `M3ETypography.emphasized` 生成：
1. **`material_ui.ThemeData`**：通过 `GetMaterialApp.builder` 中的 `material_ui.AnimatedTheme` 注入整棵应用树（并补充 `material_ui.GlobalMaterialLocalizations.delegate`），保证所有页面、嵌套 `SubNavigator`、`Get.dialog` 与 `showM3EModalBottomSheet` 均直接读取实时 M3E 主题；
2. **1:1 镜像的 legacy `flutter/material.dart` `ThemeData`**：传递给 `GetMaterialApp(theme:, darkTheme:)`，确保 GetX 路由状态与第三方组件色彩一致。

---

## 3. 分阶段实施清单

1. **Phase 0 — Git 分支与依赖准备**：切出 `feat/m3e-ui` 分支，配置 `pubspec.yaml`（`sdk: ^3.11.0`、`m3e_core: ^1.1.6`、`material_ui: ^1.12.0`、`dynamic_color`、`integration_test`）。
2. **Phase 1 — M3E 主题引擎与全局壳层**：新建 `lib/app/m3e_theme.dart`，更新 `app_color.dart`、`app_style.dart`、`local_storage_service.dart`、`app_settings_service.dart`（升级主题切换面板为 `showM3EModalBottomSheet` + `M3EBottomSheet`）、`main.dart`。
3. **Phase 2 — 主导航与公共组件**：升级 `IndexPage`（窄屏 M3E `NavigationBar` / 宽屏 `NavigationRail`）、`TabAppBar`、`ShadowCard`、`AppLoaddingWidget`（`M3EContainedLoadingIndicator`）、`AppEmptyWidget` / `AppErrorWidget`、`NetImage`（`M3ECircularWavyProgressIndicator`）、`UserPhoto`（`M3EContainer`）、`PageListView` / `PageGridView`、`DialogUtils` 与 `AppNavigator.showBottomSheet`。
4. **Phase 3 — 漫画/轻小说/资讯首页与搜索分类**：升级推荐页 Banner 与分区卡片、`M3EPopupMenuButton` 榜单筛选器、分类/专题/作者详情页、胶囊形搜索栏。
5. **Phase 4 — 详情页与核心阅读器**：详情页采用 `M3EPullToRefreshIndicator`、`M3EToggleButtonGroup` 排序与 **`M3EFabHorizontalFloatingToolbar` + `M3EFab`**；阅读器采用 **`M3ESeekbar`**、**`M3EHorizontalFloatingToolbar`** 与 `M3EBottomSheet` 目录/吐槽/设置面板。
6. **Phase 5 — 个人中心、设置、下载与辅助页**：`UserHomePage` 与 `SettingsPage` 全面采用 **`M3ESegmentedColumn` + `M3EListItem`**、`M3EToggleButtonGroup` 与 **`M3ESlider`**；下载页进度条采用 **`M3ELinearWavyProgressIndicator`**；清零硬编码 M2 色值。

---

## 4. 自动测试与 AVD 验收标准

1. **静态分析与单元测试**：
   - `flutter analyze` 零 Error；
   - `flutter test` 通过原有全部单测及新增 `test/m3e_theme_test.dart`（验证双主题色值一致性、各 M3E 变体及核心 `m3e_core` 组件与弹窗渲染）。
2. **AVD 自动化集成测试（`Medium_Phone_API_37.0`）**：
   - 启动 `Medium_Phone_API_37.0` 模拟器；
   - 运行 `integration_test/m3e_acceptance_test.dart`，自动覆盖首次免责声明确认、底栏四大 Tab 切换、漫画子 Tab 切换、主题 M3EBottomSheet 切换深浅色与种子色/变体、设置页 Tab 切换与搜索页渲染；
   - 安装 Debug APK 并通过 `adb exec-out screencap -p` 抓取关键页面亮/暗色截图，逐张核验无遮挡、无溢出、符合 M3E 视觉规范。
