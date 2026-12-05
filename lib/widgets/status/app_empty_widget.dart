import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_style.dart';

class AppEmptyWidget extends StatelessWidget {
  final Function()? onRefresh;
  final Widget? extraAction;
  const AppEmptyWidget({this.onRefresh, this.extraAction, super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: AppStyle.edgeInsetsA24,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            M3EContainer(
              Shapes.c9SidedCookie,
              width: 96,
              height: 96,
              color: colorScheme.secondaryContainer,
              child: Icon(
                Remix.inbox_2_line,
                size: 40,
                color: colorScheme.onSecondaryContainer,
              ),
            ),
            AppStyle.vGap12,
            Text(
              "这里什么都没有",
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (onRefresh != null || extraAction != null) ...[
              AppStyle.vGap12,
              Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  if (onRefresh != null)
                    M3EButton.icon(
                      style: M3EButtonStyle.tonal,
                      size: M3EButtonSize.sm,
                      onPressed: () => onRefresh?.call(),
                      icon: const Icon(Remix.refresh_line, size: 18),
                      label: const Text("重新加载"),
                    ),
                  ?extraAction,
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class M3EEmptyViewPointsWidget extends StatelessWidget {
  const M3EEmptyViewPointsWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: AppStyle.edgeInsetsA24,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            M3EContainer(
              Shapes.softBurst,
              width: 88,
              height: 88,
              color: colorScheme.secondaryContainer,
              child: Icon(
                Remix.chat_smile_2_line,
                size: 38,
                color: colorScheme.onSecondaryContainer,
              ),
            ),
            AppStyle.vGap12,
            Text(
              "暂无吐槽",
              style: textTheme.titleMedium?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            AppStyle.vGap4,
            Text(
              "还没有吐槽，快来抢沙发吧",
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
