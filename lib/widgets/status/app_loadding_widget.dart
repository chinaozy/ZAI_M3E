import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/services/app_settings_service.dart';

class AppLoaddingWidget extends StatelessWidget {
  final double size;
  const AppLoaddingWidget({this.size = 56, super.key});

  @override
  Widget build(BuildContext context) {
    final eInkMode = Get.isRegistered<AppSettingsService>() &&
        AppSettingsService.instance.eInkMode.value;
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: AppStyle.edgeInsetsA12,
        child: eInkMode
            ? Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  shape: BoxShape.circle,
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
              )
            : M3EContainedLoadingIndicator(
                width: size,
                height: size,
                containerColor: colorScheme.primaryContainer,
                indicatorColor: colorScheme.onPrimaryContainer,
              ),
      ),
    );
  }
}
