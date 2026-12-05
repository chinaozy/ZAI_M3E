import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/app_style.dart';

/// M3E 胶囊切换标签栏（统一对齐评论页“最新评论 / 热门评论”风格）
class M3EPillTabBar extends StatelessWidget implements PreferredSizeWidget {
  final List<Widget> tabs;
  final TabController? controller;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry labelPadding;
  final EdgeInsetsGeometry indicatorPadding;
  final double height;
  final AlignmentGeometry alignment;
  final bool isScrollable;

  const M3EPillTabBar({
    super.key,
    required this.tabs,
    this.controller,
    this.padding = EdgeInsets.zero,
    this.labelPadding = AppStyle.edgeInsetsH24,
    this.indicatorPadding = const EdgeInsets.symmetric(
      horizontal: 2,
      vertical: 6,
    ),
    this.height = 48.0,
    this.alignment = Alignment.centerLeft,
    this.isScrollable = true,
  });

  @override
  Size get preferredSize => Size.fromHeight(height + padding.vertical);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final tabBar = TabBar(
      controller: controller,
      isScrollable: isScrollable,
      tabAlignment: isScrollable ? TabAlignment.start : TabAlignment.fill,
      labelPadding: labelPadding,
      labelColor: colorScheme.onSecondaryContainer,
      unselectedLabelColor: colorScheme.onSurfaceVariant,
      labelStyle: textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      unselectedLabelStyle: textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w500,
      ),
      indicatorSize: TabBarIndicatorSize.tab,
      indicatorPadding: indicatorPadding,
      indicator: BoxDecoration(
        color: colorScheme.secondaryContainer,
        borderRadius: AppStyle.radiusFull,
      ),
      splashBorderRadius: AppStyle.radiusFull,
      dividerColor: Colors.transparent,
      tabs: tabs,
    );

    return Padding(
      padding: padding,
      child: isScrollable
          ? Align(
              alignment: alignment,
              child: SizedBox(
                height: height,
                child: tabBar,
              ),
            )
          : SizedBox(
              width: double.infinity,
              height: height,
              child: tabBar,
            ),
    );
  }
}
