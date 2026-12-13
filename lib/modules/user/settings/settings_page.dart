import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_color.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/m3e_theme.dart';
import 'package:zai_m3e/modules/user/settings/settings_controller.dart';
import 'package:zai_m3e/widgets/m3e_pill_tab_bar.dart';

class SettingsPage extends StatelessWidget {
  final int index;
  SettingsPage({required this.index, super.key});
  final controller = Get.put<SettingsController>(SettingsController());

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      initialIndex: index,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("设置"),
          bottom: const M3EPillTabBar(
            padding: EdgeInsets.fromLTRB(12, 0, 12, 8),
            labelPadding: AppStyle.edgeInsetsH20,
            tabs: [
              Tab(text: "常规"),
              Tab(text: "漫画"),
              Tab(text: "小说"),
              Tab(text: "下载"),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            buildGeneralSettings(context),
            buildComicSettings(context),
            buildNovelSettings(context),
            buildDownloadSettings(context),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String title) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
      child: Text(
        title,
        style: textTheme.labelLarge?.copyWith(
          color: colorScheme.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget buildGeneralSettings(BuildContext context) {
    return Obx(
      () => ListView(
        padding: AppStyle.edgeInsetsH12.copyWith(bottom: 24),
        children: [
          _sectionHeader(context, "外观与 M3E 主题"),
          M3ESegmentedColumn(
            outerRadius: 24,
            innerRadius: 4,
            gap: 3,
            padding: EdgeInsets.zero,
            children: [
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                title: const Text("主题色与风格"),
                subtitle: Text(
                  "${controller.settings.useDynamicColor.value ? '动态取色' : '预设色板'} · ${M3EThemeBuilder.variantLabel(M3EThemeBuilder.variantFromIndex(controller.settings.m3eColorVariantIndex.value))}",
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => controller.settings.changeTheme(context),
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                value: controller.settings.eInkMode.value,
                onChanged: (e) {
                  controller.settings.setEInkMode(e);
                },
                title: const Text("E-Ink 模式"),
                subtitle: const Text("关闭翻页动画和首页轮播，开启音量键翻页"),
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                value: controller.settings.useSystemFontSize.value,
                onChanged: (e) {
                  controller.settings.setUseSystemFontSize(e);
                },
                title: const Text("字体大小跟随系统"),
                subtitle: const Text("开启可能会有布局错乱"),
              ),
            ],
          ),
          _sectionHeader(context, "缓存管理"),
          M3ESegmentedColumn(
            outerRadius: 24,
            innerRadius: 4,
            gap: 3,
            padding: EdgeInsets.zero,
            children: [
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                title: const Text("清除图片缓存"),
                subtitle: Text(controller.imageCacheSize.value),
                trailing: M3EButton(
                  style: M3EButtonStyle.tonal,
                  size: M3EButtonSize.xs,
                  onPressed: controller.cleanImageCache,
                  child: const Text("清除"),
                ),
              ),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                title: const Text("清除小说缓存"),
                subtitle: Text(controller.novelCacheSize.value),
                trailing: M3EButton(
                  style: M3EButtonStyle.tonal,
                  size: M3EButtonSize.xs,
                  onPressed: controller.cleanNovelCache,
                  child: const Text("清除"),
                ),
              ),
            ],
          ),
          _sectionHeader(context, "阅读辅助"),
          M3ESegmentedColumn(
            outerRadius: 24,
            innerRadius: 4,
            gap: 3,
            padding: EdgeInsets.zero,
            children: [
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                value: controller.settings.collectHideComic.value,
                onChanged: (e) {
                  controller.settings.setCollectHideComic(e);
                },
                title: const Text("自动收藏神隐漫画"),
                subtitle: const Text("浏览神隐漫画时自动添加到本机收藏"),
              ),
            ],
          ),
          _sectionHeader(context, "网络"),
          M3ESegmentedColumn(
            outerRadius: 24,
            innerRadius: 4,
            gap: 3,
            padding: EdgeInsets.zero,
            children: [
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                value: controller.settings.enableCustomDns.value,
                onChanged: (e) {
                  controller.settings.setEnableCustomDns(e);
                },
                title: const Text("内置 DNS 解析"),
                subtitle: const Text("缓解 DNS 污染问题"),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildComicSettings(BuildContext context) {
    return Obx(
      () => ListView(
        padding: AppStyle.edgeInsetsH12.copyWith(bottom: 24),
        children: [
          _sectionHeader(context, "画质与阅读方向"),
          M3ESegmentedColumn(
            outerRadius: 24,
            innerRadius: 4,
            gap: 3,
            padding: EdgeInsets.zero,
            children: [
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                value: controller.settings.comicReaderHD.value,
                onChanged: (e) {
                  controller.settings.setComicReaderHD(e);
                },
                title: const Text("优先加载高清图"),
                subtitle: const Text("部分单行本可能未分页"),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    const Expanded(child: Text("阅读方向")),
                    M3EToggleButtonGroup(
                      type: M3EButtonGroupType.connected,
                      size: M3EButtonSize.xs,
                      selectedIndex:
                          controller.settings.comicReaderDirection.value == 0
                              ? 0
                              : controller.settings.comicReaderDirection.value ==
                                      2
                                  ? 1
                                  : 2,
                      onSelectedIndexChanged: (idx) {
                        if (idx == 0) {
                          controller.settings.setComicReaderDirection(0);
                        } else if (idx == 1) {
                          controller.settings.setComicReaderDirection(2);
                        } else if (idx == 2) {
                          controller.settings.setComicReaderDirection(1);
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
            ],
          ),
          _sectionHeader(context, "交互与界面"),
          M3ESegmentedColumn(
            outerRadius: 24,
            innerRadius: 4,
            gap: 3,
            padding: EdgeInsets.zero,
            children: [
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                value: controller.settings.comicReaderLeftHandMode.value,
                onChanged: (e) {
                  controller.settings.setComicReaderLeftHandMode(e);
                },
                title: const Text("操作反转"),
                subtitle: const Text("点击左侧下一页，右侧上一页"),
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                value: controller.settings.comicReaderFullScreen.value,
                onChanged: (e) {
                  controller.settings.setComicReaderFullScreen(e);
                },
                title: const Text("隐藏状态栏"),
                subtitle: const Text("全屏沉浸阅读"),
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                value: controller.settings.comicReaderShowStatus.value,
                onChanged: (e) {
                  controller.settings.setComicReaderShowStatus(e);
                },
                title: const Text("显示状态信息"),
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                value: controller.settings.comicReaderShowViewPoint.value,
                onChanged: (e) {
                  controller.settings.setComicReaderShowViewPoint(e);
                },
                title: const Text("显示吐槽"),
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                value: controller.settings.comicReaderOldViewPoint.value,
                onChanged: (e) {
                  controller.settings.setComicReaderOldViewPoint(e);
                },
                title: const Text("旧版吐槽"),
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                value: controller.settings.comicReaderPageAnimation.value,
                onChanged: (e) {
                  controller.settings.setComicReaderPageAnimation(e);
                },
                title: const Text("翻页动画"),
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                value: controller.settings.comicReaderVolumeKeyTurnPage.value,
                onChanged: (e) {
                  controller.settings.setComicReaderVolumeKeyTurnPage(e);
                },
                title: const Text("音量键翻页"),
              ),
            ],
          ),
          _sectionHeader(context, "搜索"),
          M3ESegmentedColumn(
            outerRadius: 24,
            innerRadius: 4,
            gap: 3,
            padding: EdgeInsets.zero,
            children: [
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                value: controller.settings.comicAdvancedSearch.value,
                onChanged: (e) {
                  controller.settings.setComicAdvancedSearch(e);
                },
                title: const Text("高级搜索"),
                subtitle: const Text("启用全量索引检索全体漫画，支持标签筛选与状态标识"),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildNovelSettings(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Obx(
      () => ListView(
        padding: AppStyle.edgeInsetsH12.copyWith(bottom: 24),
        children: [
          _sectionHeader(context, "翻页与交互"),
          M3ESegmentedColumn(
            outerRadius: 24,
            innerRadius: 4,
            gap: 3,
            padding: EdgeInsets.zero,
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    const Expanded(child: Text("阅读方向")),
                    M3EToggleButtonGroup(
                      type: M3EButtonGroupType.connected,
                      size: M3EButtonSize.xs,
                      selectedIndex:
                          controller.settings.novelReaderDirection.value == 0
                              ? 0
                              : controller.settings.novelReaderDirection.value ==
                                      2
                                  ? 1
                                  : 2,
                      onSelectedIndexChanged: (idx) {
                        if (idx == 0) {
                          controller.settings.setNovelReaderDirection(0);
                        } else if (idx == 1) {
                          controller.settings.setNovelReaderDirection(2);
                        } else if (idx == 2) {
                          controller.settings.setNovelReaderDirection(1);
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
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                value: controller.settings.novelReaderLeftHandMode.value,
                onChanged: (e) {
                  controller.settings.setNovelReaderLeftHandMode(e);
                },
                title: const Text("操作反转"),
                subtitle: const Text("点击左侧下一页，右侧上一页"),
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                value: controller.settings.novelReaderFullScreen.value,
                onChanged: (e) {
                  controller.settings.setNovelReaderFullScreen(e);
                },
                title: const Text("隐藏状态栏"),
                subtitle: const Text("全屏沉浸阅读"),
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                value: controller.settings.novelReaderShowStatus.value,
                onChanged: (e) {
                  controller.settings.setNovelReaderShowStatus(e);
                },
                title: const Text("显示状态信息"),
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                value: controller.settings.novelReaderPageAnimation.value,
                onChanged: (e) {
                  controller.settings.setNovelReaderPageAnimation(e);
                },
                title: const Text("翻页动画"),
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                value: controller.settings.novelReaderVolumeKeyTurnPage.value,
                onChanged: (e) {
                  controller.settings.setNovelReaderVolumeKeyTurnPage(e);
                },
                title: const Text("音量键翻页"),
              ),
            ],
          ),
          _sectionHeader(context, "排版与阅读主题"),
          M3ESegmentedColumn(
            outerRadius: 24,
            innerRadius: 4,
            gap: 3,
            padding: EdgeInsets.zero,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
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
                            "${controller.settings.novelReaderFontSize.value}",
                            style: textTheme.labelMedium?.copyWith(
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
                      value: controller.settings.novelReaderFontSize.value
                          .toDouble()
                          .clamp(10, 36),
                      label:
                          "${controller.settings.novelReaderFontSize.value}",
                      onChanged: (v) {
                        controller.settings.setNovelReaderFontSize(v.round());
                      },
                    ),
                  ],
                ),
              ),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                title: const Text("字体"),
                subtitle: Text(controller.settings.novelReaderFontName),
                onTap: controller.showNovelReaderFontDialog,
                trailing: const Icon(Icons.chevron_right),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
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
                            controller.settings.novelReaderLineSpacing.value
                                .toStringAsFixed(1),
                            style: textTheme.labelMedium?.copyWith(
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
                      value: controller.settings.novelReaderLineSpacing.value
                          .clamp(1.0, 3.0),
                      label: controller.settings.novelReaderLineSpacing.value
                          .toStringAsFixed(1),
                      onChanged: (v) {
                        controller.settings.setNovelReaderLineSpacing(
                          double.parse(v.toStringAsFixed(1)),
                        );
                      },
                    ),
                  ],
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    const Expanded(child: Text("阅读主题")),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: AppColor.novelThemes.keys.map((e) {
                        final selected =
                            controller.settings.novelReaderTheme.value == e;
                        return GestureDetector(
                          onTap: () {
                            controller.settings.setNovelReaderTheme(e);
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
                                    color: AppColor.novelThemes[e]!.last,
                                  )
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ],
          ),
          AppStyle.vGap12,
          Container(
            padding: AppStyle.edgeInsetsA12,
            decoration: BoxDecoration(
              borderRadius: AppStyle.radius20,
              color: AppColor
                  .novelThemes[controller.settings.novelReaderTheme.value]!
                  .first,
              border: Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.4),
              ),
            ),
            child: Text(
              """这是一段测试文字，可以预览上面的设置效果。

　　晋太元中，武陵人捕鱼为业。缘溪行，忘路之远近。忽逢桃花林，夹岸数百步，中无杂树，芳草鲜美，落英缤纷。渔人甚异之，复前行，欲穷其林。
　　林尽水源，便得一山，山有小口，仿佛若有光。便舍船，从口入。初极狭，才通人。复行数十步，豁然开朗。土地平旷，屋舍俨然，有良田、美池、桑竹之属。阡陌交通，鸡犬相闻。其中往来种作，男女衣着，悉如外人。黄发垂髫，并怡然自乐……""",
              textScaler: const TextScaler.linear(1.0),
              style: TextStyle(
                fontFamily: controller.settings.novelReaderFontFamily,
                fontSize:
                    controller.settings.novelReaderFontSize.value.toDouble(),
                height: controller.settings.novelReaderLineSpacing.value,
                color: AppColor
                    .novelThemes[controller.settings.novelReaderTheme.value]!
                    .last,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildDownloadSettings(BuildContext context) {
    return Obx(
      () => ListView(
        padding: AppStyle.edgeInsetsH12.copyWith(bottom: 24),
        children: [
          _sectionHeader(context, "下载策略"),
          M3ESegmentedColumn(
            outerRadius: 24,
            innerRadius: 4,
            gap: 3,
            padding: EdgeInsets.zero,
            children: [
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                value: controller.settings.downloadAllowCellular.value,
                onChanged: (e) {
                  controller.settings.setDownloadAllowCellular(e);
                },
                title: const Text("允许使用流量下载"),
              ),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                title: const Text("漫画最大任务数"),
                onTap: controller.setDownloadComicTask,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      controller.settings.downloadComicTaskCount.value == 0
                          ? "无限制"
                          : "${controller.settings.downloadComicTaskCount} 个",
                    ),
                    AppStyle.hGap4,
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                title: const Text("小说最大任务数"),
                onTap: controller.setDownloadNovelTask,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      controller.settings.downloadNovelTaskCount.value == 0
                          ? "无限制"
                          : "${controller.settings.downloadNovelTaskCount} 个",
                    ),
                    AppStyle.hGap4,
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
