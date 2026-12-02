import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';

class RefreshUntilWidget extends StatefulWidget {
  final Future Function() onRefresh;
  final String text;

  const RefreshUntilWidget({
    super.key,
    required this.onRefresh,
    required this.text,
  });

  @override
  State<RefreshUntilWidget> createState() => _RefreshUntilWidgetState();
}

class _RefreshUntilWidgetState extends State<RefreshUntilWidget>
    with TickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    duration: const Duration(seconds: 1),
    vsync: this,
  );
  late final Animation<double> _animation = CurvedAnimation(
    parent: _controller,
    curve: Curves.linear,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return M3EButton.icon(
      style: M3EButtonStyle.tonal,
      size: M3EButtonSize.xs,
      onPressed: () async {
        _controller.repeat();
        await Future.wait([
          widget.onRefresh(),
          Future.delayed(const Duration(seconds: 1)),
        ]);
        if (mounted) {
          _controller.stop(canceled: false);
        }
      },
      icon: RotationTransition(
        turns: _animation,
        child: const Icon(Remix.refresh_line, size: 16),
      ),
      label: Text(widget.text),
    );
  }
}
