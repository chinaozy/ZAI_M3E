import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/app_style.dart';

class TabAppBar extends StatelessWidget implements PreferredSizeWidget {
  final List<Tab> tabs;
  final TabController? controller;
  final Widget? leading;
  final Widget? action;
  const TabAppBar({
    required this.tabs,
    this.controller,
    this.leading,
    this.action,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;
    final topPadding = MediaQuery.of(context).padding.top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark
          ? SystemUiOverlayStyle.light.copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: Colors.transparent,
            )
          : SystemUiOverlayStyle.dark.copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: Colors.transparent,
            ),
      child: Container(
        color: colorScheme.surface,
        padding: EdgeInsets.only(top: topPadding, left: 6, right: 8),
        height: 60 + topPadding,
        child: Row(
          children: [
            ?leading,
            Expanded(
              child: TabBar(
                isScrollable: true,
                controller: controller,
                labelColor: colorScheme.onSecondaryContainer,
                tabAlignment: TabAlignment.start,
                unselectedLabelColor: colorScheme.onSurfaceVariant,
                labelStyle: textTheme.titleMedium?.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
                unselectedLabelStyle: textTheme.titleMedium?.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
                labelPadding: AppStyle.edgeInsetsH12,
                indicatorSize: TabBarIndicatorSize.tab,
                indicatorPadding: const EdgeInsets.symmetric(
                  horizontal: 2,
                  vertical: 8,
                ),
                indicator: BoxDecoration(
                  color: colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                splashBorderRadius: BorderRadius.circular(999),
                dividerColor: Colors.transparent,
                tabs: tabs,
              ),
            ),
            if (action != null) ...[
              AppStyle.hGap4,
              action!,
            ],
          ],
        ),
      ),
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(60 + AppStyle.statusBarHeight);
}
