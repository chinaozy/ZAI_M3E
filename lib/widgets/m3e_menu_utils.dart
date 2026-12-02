import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';

/// Computes a compact popup menu width fitting the widest label cleanly.
double calculateCompactMenuWidth(
  BuildContext context,
  Iterable<String> labels, {
  bool hasLeadingIcon = false,
  bool isCheckable = false,
}) {
  final textTheme = Theme.of(context).textTheme;
  final textStyle = textTheme.labelLarge ?? const TextStyle(fontSize: 14);
  final textScaler = MediaQuery.textScalerOf(context);
  final textDirection = Directionality.of(context);

  double maxTextWidth = 0;
  for (final label in labels) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: textStyle),
      maxLines: 1,
      textDirection: textDirection,
      textScaler: textScaler,
    )..layout();
    if (painter.width > maxTextWidth) {
      maxTextWidth = painter.width;
    }
  }

  final leadingAllowance = isCheckable
      ? 44.0
      : hasLeadingIcon
          ? 36.0
          : 0.0;
  final width = (maxTextWidth + leadingAllowance + 44.0).ceilToDouble();
  return width.clamp(96.0, 240.0);
}

/// Builds an [M3EMenuStyle] sized tightly to [labels] plus horizontal padding.
M3EMenuStyle compactMenuStyle(
  BuildContext context,
  Iterable<String> labels, {
  bool hasLeadingIcon = false,
  bool isCheckable = false,
}) {
  final width = calculateCompactMenuWidth(
    context,
    labels,
    hasLeadingIcon: hasLeadingIcon,
    isCheckable: isCheckable,
  );
  return M3EMenuStyle(minWidth: width, maxWidth: width);
}
