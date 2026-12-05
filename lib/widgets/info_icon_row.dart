import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/app_style.dart';

/// 带前置小图标的单行信息展示组件
class InfoIconRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? iconColor;
  final TextStyle? textStyle;
  final double iconSize;

  const InfoIconRow({
    super.key,
    required this.icon,
    required this.text,
    this.iconColor,
    this.textStyle,
    this.iconSize = 14,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor =
        iconColor ?? textStyle?.color ?? Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      children: [
        Icon(
          icon,
          size: iconSize,
          color: effectiveColor,
        ),
        AppStyle.hGap4,
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textStyle,
          ),
        ),
      ],
    );
  }
}
