import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/services/app_settings_service.dart';

class ShadowCard extends StatelessWidget {
  final Widget child;
  final double radius;
  final Color? color;
  final Function()? onTap;
  final Function()? onLongPress;
  const ShadowCard({
    required this.child,
    this.radius = 16.0,
    this.color,
    this.onTap,
    this.onLongPress,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final eInkMode = Get.isRegistered<AppSettingsService>() &&
        AppSettingsService.instance.eInkMode.value;
    final effectiveColor = color ?? colorScheme.surfaceContainerLow;
    final borderRadius = BorderRadius.circular(radius);

    return Material(
      color: effectiveColor,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: borderRadius,
        side: eInkMode
            ? BorderSide(color: colorScheme.outlineVariant)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: borderRadius,
        onTap: onTap,
        onLongPress: onLongPress,
        child: child,
      ),
    );
  }
}
