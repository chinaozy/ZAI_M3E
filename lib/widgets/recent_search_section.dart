import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_style.dart';

/// 最近搜索面包屑标签区（支持点击搜索、单项删除与右上角清空确认）
class RecentSearchSection extends StatelessWidget {
  final List<String> history;
  final ValueChanged<String> onTapKeyword;
  final ValueChanged<String> onDeleteKeyword;
  final VoidCallback onClearAll;

  const RecentSearchSection({
    super.key,
    required this.history,
    required this.onTapKeyword,
    required this.onDeleteKeyword,
    required this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (history.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              M3EContainer(
                Shapes.softBurst,
                width: 80,
                height: 80,
                color: colorScheme.surfaceContainerHigh,
                child: Icon(
                  Remix.search_2_line,
                  size: 32,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              AppStyle.vGap12,
              Text(
                "暂无最近搜索",
                style: textTheme.titleSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final chips = history
        .map(
          (keyword) => InputChip(
            label: Text(
              keyword,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelLarge?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w500,
              ),
            ),
            avatar: Icon(
              Remix.history_line,
              size: 15,
              color: colorScheme.primary,
            ),
            deleteIcon: Icon(
              Icons.close_rounded,
              size: 16,
              color: colorScheme.onSurfaceVariant,
            ),
            deleteButtonTooltipMessage: "删除",
            shape: const StadiumBorder(),
            side: BorderSide.none,
            backgroundColor: colorScheme.surfaceContainerHigh,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onPressed: () => onTapKeyword(keyword),
            onDeleted: () => onDeleteKeyword(keyword),
          ),
        )
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Row(
          children: [
            Icon(
              Remix.time_line,
              size: 18,
              color: colorScheme.primary,
            ),
            AppStyle.hGap8,
            Expanded(
              child: Text(
                "最近搜索",
                style: textTheme.titleSmall?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            M3EButton.icon(
              style: M3EButtonStyle.text,
              size: M3EButtonSize.xs,
              onPressed: onClearAll,
              icon: Icon(
                Remix.delete_bin_line,
                size: 16,
                color: colorScheme.error,
              ),
              label: Text(
                "清空搜索",
                style: TextStyle(color: colorScheme.error),
              ),
            ),
          ],
        ),
        AppStyle.vGap12,
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: chips,
        ),
      ],
    );
  }
}
