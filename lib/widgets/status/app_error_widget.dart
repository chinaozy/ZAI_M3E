import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/utils.dart';

class AppErrorWidget extends StatelessWidget {
  final Function()? onRefresh;
  final String errorMsg;
  final Error? error;
  const AppErrorWidget(
      {this.errorMsg = "", this.onRefresh, this.error, super.key});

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
              width: 96,
              height: 96,
              color: colorScheme.errorContainer,
              child: Icon(
                Remix.wifi_off_line,
                size: 40,
                color: colorScheme.onErrorContainer,
              ),
            ),
            AppStyle.vGap12,
            Text(
              errorMsg.isEmpty ? "加载遇到一点问题" : errorMsg,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            AppStyle.vGap12,
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                M3EButton.icon(
                  style: M3EButtonStyle.filled,
                  size: M3EButtonSize.sm,
                  onPressed: () => onRefresh?.call(),
                  icon: const Icon(Remix.refresh_line, size: 18),
                  label: const Text("点击刷新"),
                ),
                if (error != null)
                  M3EButton.icon(
                    style: M3EButtonStyle.outlined,
                    size: M3EButtonSize.sm,
                    onPressed: () {
                      Utils.copyText(
                          "$errorMsg\n${error?.stackTrace?.toString()}");
                      SmartDialog.showToast("已复制详细信息");
                    },
                    icon: const Icon(Remix.file_copy_line, size: 18),
                    label: const Text("复制详细信息"),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
