import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/widgets/net_image.dart';

class UserPhoto extends StatelessWidget {
  final String? url;
  final bool showBoder;
  final double size;
  final Shapes shape;
  const UserPhoto({
    this.url,
    this.showBoder = true,
    this.size = 48,
    this.shape = Shapes.c9SidedCookie,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    if (url == null || (url?.isEmpty ?? true)) {
      return M3EContainer(
        shape,
        width: size,
        height: size,
        color: colorScheme.primaryContainer,
        border: showBoder
            ? BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.4),
              )
            : BorderSide.none,
        child: Icon(
          Remix.user_fill,
          color: colorScheme.onPrimaryContainer,
          size: size * 0.48,
        ),
      );
    }
    return M3EContainer(
      shape,
      width: size,
      height: size,
      color: colorScheme.surfaceContainerHighest,
      border: showBoder
          ? BorderSide(
              color: colorScheme.outlineVariant.withValues(alpha: 0.4),
            )
          : BorderSide.none,
      child: NetImage(
        url!,
        width: size,
        height: size,
        borderRadius: 0,
      ),
    );
  }
}
