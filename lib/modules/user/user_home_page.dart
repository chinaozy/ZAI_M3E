import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:url_launcher/url_launcher_string.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/dialog_utils.dart';
import 'package:zai_m3e/app/m3e_theme.dart';
import 'package:zai_m3e/modules/user/user_home_controller.dart';
import 'package:zai_m3e/services/app_settings_service.dart';
import 'package:zai_m3e/services/comic_download_service.dart';
import 'package:zai_m3e/services/novel_download_service.dart';
import 'package:zai_m3e/services/user_service.dart';
import 'package:zai_m3e/widgets/shadow_card.dart';
import 'package:zai_m3e/widgets/user_photo.dart';

class UserHomePage extends GetView<UserHomeController> {
  const UserHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: isDark
            ? SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: Colors.transparent,
              )
            : SystemUiOverlayStyle.dark.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: Colors.transparent,
              ),
        child: SafeArea(
          child: M3EPullToRefreshIndicator(
            onRefresh: UserService.instance.refreshProfile,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppStyle.edgeInsetsH12.copyWith(top: 12, bottom: 24),
              children: [
                // 用户名片卡
                Obx(
                  () => ShadowCard(
                    radius: 24,
                    color: colorScheme.surfaceContainerLow,
                    onTap: UserService.instance.logined.value
                        ? null
                        : controller.login,
                    child: Padding(
                      padding: AppStyle.edgeInsetsA12.copyWith(
                        left: 16,
                        right: 12,
                        top: 16,
                        bottom: 16,
                      ),
                      child: UserService.instance.logined.value
                          ? Row(
                              children: [
                                UserPhoto(
                                  url: UserService.instance.photo,
                                  size: 56,
                                  shape: Shapes.c9SidedCookie,
                                ),
                                AppStyle.hGap12,
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        spacing: 6,
                                        children: [
                                          Text(
                                            UserService.instance.userProfile
                                                    .value?.nickname ??
                                                UserService.instance.nickname,
                                            style:
                                                textTheme.titleMedium?.copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: colorScheme.onSurface,
                                            ),
                                          ),
                                          if (UserService
                                                  .instance
                                                  .userProfile
                                                  .value
                                                  ?.userfeeinfo
                                                  ?.isVip ??
                                              false)
                                            Image.asset(
                                              "assets/images/vip.png",
                                              height: 16,
                                            ),
                                          if (UserService.instance.userProfile
                                                  .value?.userLevel !=
                                              null)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: colorScheme
                                                    .secondaryContainer,
                                                borderRadius:
                                                    AppStyle.radiusFull,
                                              ),
                                              child: Text(
                                                "Lv.${UserService.instance.userProfile.value!.userLevel}",
                                                style: textTheme.labelSmall
                                                    ?.copyWith(
                                                  color: colorScheme
                                                      .onSecondaryContainer,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      AppStyle.vGap4,
                                      Text(
                                        UserService.instance.isVip
                                            ? UserService.instance.vipInfo
                                            : UserService.instance.sign,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.bodySmall?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton.filledTonal(
                                  tooltip: "退出登录",
                                  onPressed: controller.logout,
                                  icon: const Icon(Remix.logout_box_r_line,
                                      size: 20),
                                ),
                              ],
                            )
                          : Row(
                              children: [
                                const UserPhoto(
                                  url: "",
                                  size: 56,
                                  shape: Shapes.c9SidedCookie,
                                ),
                                AppStyle.hGap12,
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "未登录",
                                        style: textTheme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: colorScheme.onSurface,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        "点击前往登录，同步订阅与阅读记录",
                                        style: textTheme.bodySmall?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                M3EButton(
                                  style: M3EButtonStyle.tonal,
                                  size: M3EButtonSize.xs,
                                  onPressed: controller.login,
                                  child: const Text("登录"),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),

                // 账号功能组（登录后可见）
                Obx(
                  () => Visibility(
                    visible: UserService.instance.logined.value,
                    child: Padding(
                      padding: AppStyle.edgeInsetsT12,
                      child: M3ESegmentedColumn(
                        outerRadius: 24,
                        innerRadius: 4,
                        gap: 3,
                        padding: EdgeInsets.zero,
                        onTap: (index) {
                          if (index == 0) {
                            controller.toUserSubscribe();
                          } else {
                            controller.toUserHistory();
                          }
                        },
                        children: [
                          M3EListItem(
                            leading: Icon(Remix.heart_line,
                                color: colorScheme.primary),
                            headline: const Text("我的订阅"),
                            trailing: Icon(Icons.chevron_right,
                                color: colorScheme.onSurfaceVariant),
                          ),
                          M3EListItem(
                            leading: Icon(Remix.history_line,
                                color: colorScheme.primary),
                            headline: const Text("浏览记录"),
                            trailing: Icon(Icons.chevron_right,
                                color: colorScheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                AppStyle.vGap12,

                // 本机内容与下载管理组
                Obx(
                  () => M3ESegmentedColumn(
                    outerRadius: 24,
                    innerRadius: 4,
                    gap: 3,
                    padding: EdgeInsets.zero,
                    onTap: (index) {
                      if (index == 0) {
                        controller.toFavorite();
                      } else if (index == 1) {
                        controller.comicDownload();
                      } else {
                        controller.novelDownload();
                      }
                    },
                    children: [
                      M3EListItem(
                        leading:
                            Icon(Remix.star_line, color: colorScheme.secondary),
                        headline: const Text("本机收藏"),
                        trailing: Icon(Icons.chevron_right,
                            color: colorScheme.onSurfaceVariant),
                      ),
                      M3EListItem(
                        leading: Icon(Remix.download_line,
                            color: colorScheme.secondary),
                        headline: const Text("漫画下载"),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (ComicDownloadService
                                .instance.taskQueues.isNotEmpty)
                              Badge(
                                label: Text(
                                  "${ComicDownloadService.instance.taskQueues.length}",
                                ),
                              ),
                            AppStyle.hGap4,
                            Icon(Icons.chevron_right,
                                color: colorScheme.onSurfaceVariant),
                          ],
                        ),
                      ),
                      M3EListItem(
                        leading: Icon(Remix.download_2_line,
                            color: colorScheme.secondary),
                        headline: const Text("小说下载"),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (NovelDownloadService
                                .instance.taskQueues.isNotEmpty)
                              Badge(
                                label: Text(
                                  "${NovelDownloadService.instance.taskQueues.length}",
                                ),
                              ),
                            AppStyle.hGap4,
                            Icon(Icons.chevron_right,
                                color: colorScheme.onSurfaceVariant),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                AppStyle.vGap12,

                // 主题与设置组
                Obx(() {
                  final settings = AppSettingsService.instance;
                  final seedColor = Color(settings.m3eSeedColor.value);
                  final variant = M3EThemeBuilder.variantFromIndex(
                      settings.m3eColorVariantIndex.value);
                  return M3ESegmentedColumn(
                    outerRadius: 24,
                    innerRadius: 4,
                    gap: 3,
                    padding: EdgeInsets.zero,
                    onTap: (index) {
                      if (index == 0) {
                        controller.setTheme(context);
                      } else {
                        controller.toSettings();
                      }
                    },
                    children: [
                      M3EListItem(
                        leading: Icon(
                          isDark ? Remix.moon_line : Remix.sun_line,
                          color: colorScheme.tertiary,
                        ),
                        headline: const Text("外观与 M3E 主题"),
                        supportingText: Text(
                          "${settings.useDynamicColor.value ? '动态取色' : '自定义色板'} · ${M3EThemeBuilder.variantLabel(variant)}",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            M3EContainer(
                              Shapes.c9SidedCookie,
                              width: 22,
                              height: 22,
                              color: settings.useDynamicColor.value
                                  ? colorScheme.primary
                                  : seedColor,
                              child: const SizedBox.shrink(),
                            ),
                            AppStyle.hGap8,
                            Icon(Icons.chevron_right,
                                color: colorScheme.onSurfaceVariant),
                          ],
                        ),
                      ),
                      M3EListItem(
                        leading: Icon(Remix.settings_line,
                            color: colorScheme.tertiary),
                        headline: const Text("更多设置"),
                        trailing: Icon(Icons.chevron_right,
                            color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  );
                }),

                AppStyle.vGap12,

                // 关于与信息组
                M3ESegmentedColumn(
                  outerRadius: 24,
                  innerRadius: 4,
                  gap: 3,
                  padding: EdgeInsets.zero,
                  onTap: (index) {
                    if (index == 0) {
                      DialogUtils.showStatement();
                    } else if (index == 1) {
                      launchUrlString(
                        "https://github.com/chinaozy/ZAI_M3E",
                        mode: LaunchMode.externalApplication,
                      );
                    } else if (index == 2) {
                      controller.checkUpdate();
                    } else {
                      controller.about();
                    }
                  },
                  children: [
                    M3EListItem(
                      leading: Icon(Remix.error_warning_line,
                          color: colorScheme.onSurfaceVariant),
                      headline: const Text("免责声明"),
                      trailing: Icon(Icons.chevron_right,
                          color: colorScheme.onSurfaceVariant),
                    ),
                    M3EListItem(
                      leading: Icon(Remix.github_fill,
                          color: colorScheme.onSurfaceVariant),
                      headline: const Text("开源主页"),
                      trailing: Icon(Icons.chevron_right,
                          color: colorScheme.onSurfaceVariant),
                    ),
                    M3EListItem(
                      leading: Icon(Remix.upload_2_line,
                          color: colorScheme.onSurfaceVariant),
                      headline: const Text("检查更新"),
                      trailing: Icon(Icons.chevron_right,
                          color: colorScheme.onSurfaceVariant),
                    ),
                    M3EListItem(
                      leading: Icon(Remix.information_line,
                          color: colorScheme.onSurfaceVariant),
                      headline: const Text("关于APP"),
                      trailing: Icon(Icons.chevron_right,
                          color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
