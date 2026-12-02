import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// 可展开收起且不可内部滚动的可选中文本容器
/// 当文本未超出 [maxLines] 时自动隐藏 [hintBuilder] 与折叠交互
class ExpandableSelectableText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final int maxLines;
  final bool expanded;
  final VoidCallback? onToggle;
  final Duration duration;
  final EdgeInsetsGeometry padding;
  final BorderRadius? borderRadius;
  final Widget Function(BuildContext context, bool expanded)? hintBuilder;

  const ExpandableSelectableText({
    super.key,
    required this.text,
    this.style,
    this.maxLines = 3,
    required this.expanded,
    this.onToggle,
    this.duration = const Duration(milliseconds: 240),
    this.padding = EdgeInsets.zero,
    this.borderRadius,
    this.hintBuilder,
  });

  @override
  State<ExpandableSelectableText> createState() =>
      _ExpandableSelectableTextState();
}

class _ExpandableSelectableTextState extends State<ExpandableSelectableText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: widget.expanded ? 1.0 : 0.0,
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
  }

  @override
  void didUpdateWidget(covariant ExpandableSelectableText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }
    if (oldWidget.expanded != widget.expanded) {
      if (widget.duration == Duration.zero) {
        _controller.value = widget.expanded ? 1.0 : 0.0;
      } else if (widget.expanded) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = widget.style ?? DefaultTextStyle.of(context).style;
    final textDirection = Directionality.of(context);
    final textScaler = MediaQuery.textScalerOf(context);
    final locale = Localizations.maybeLocaleOf(context);
    final textHeightBehavior = DefaultTextStyle.of(context).textHeightBehavior;
    final horizontalPadding = widget.padding.resolve(textDirection).horizontal;

    return LayoutBuilder(
      builder: (context, constraints) {
        final rawMaxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final textMaxWidth =
            math.max(0.0, rawMaxWidth - horizontalPadding);

        final collapsedPainter = TextPainter(
          text: TextSpan(text: widget.text, style: effectiveStyle),
          maxLines: widget.maxLines,
          textDirection: textDirection,
          textScaler: textScaler,
          locale: locale,
          textHeightBehavior: textHeightBehavior,
        )..layout(maxWidth: textMaxWidth);

        if (!collapsedPainter.didExceedMaxLines) {
          collapsedPainter.dispose();
          return SizedBox(
            width: double.infinity,
            child: Padding(
              padding: widget.padding,
              child: SelectableText(
                widget.text,
                style: effectiveStyle,
                scrollPhysics: const NeverScrollableScrollPhysics(),
              ),
            ),
          );
        }

        final expandedPainter = TextPainter(
          text: TextSpan(text: widget.text, style: effectiveStyle),
          maxLines: null,
          textDirection: textDirection,
          textScaler: textScaler,
          locale: locale,
          textHeightBehavior: textHeightBehavior,
        )..layout(maxWidth: textMaxWidth);

        final collapsedHeight = collapsedPainter.height.ceilToDouble();
        final expandedHeight =
            math.max(collapsedHeight, expandedPainter.height.ceilToDouble());
        collapsedPainter.dispose();
        expandedPainter.dispose();

        final animatedContent = AnimatedBuilder(
          animation: _animation,
          builder: (context, child) {
            final isDismissed = !widget.expanded &&
                _controller.status == AnimationStatus.dismissed;
            if (isDismissed) {
              return SelectableText(
                widget.text,
                style: effectiveStyle,
                maxLines: widget.maxLines,
                scrollPhysics: const NeverScrollableScrollPhysics(),
                onTap: widget.onToggle,
              );
            }
            if (widget.expanded &&
                _controller.status == AnimationStatus.completed) {
              return child!;
            }

            final currentHeight = lerpDouble(
                  collapsedHeight,
                  expandedHeight,
                  _animation.value,
                ) ??
                collapsedHeight;

            return ClipRect(
              child: SizedBox(
                width: textMaxWidth,
                height: currentHeight.clamp(0.0, expandedHeight),
                child: OverflowBox(
                  alignment: Alignment.topLeft,
                  minWidth: textMaxWidth,
                  maxWidth: textMaxWidth,
                  minHeight: 0,
                  maxHeight: double.infinity,
                  child: child,
                ),
              ),
            );
          },
          child: SelectableText(
            widget.text,
            style: effectiveStyle,
            scrollPhysics: const NeverScrollableScrollPhysics(),
            onTap: widget.onToggle,
          ),
        );

        final content = Padding(
          padding: widget.padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              animatedContent,
              if (widget.hintBuilder != null)
                widget.hintBuilder!(context, widget.expanded),
            ],
          ),
        );

        if (widget.onToggle == null) {
          return content;
        }
        return InkWell(
          borderRadius: widget.borderRadius,
          onTap: widget.onToggle,
          child: content,
        );
      },
    );
  }
}
