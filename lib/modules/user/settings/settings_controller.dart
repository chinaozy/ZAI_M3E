import 'package:extended_image/extended_image.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/dialog_utils.dart';
import 'package:zai_m3e/services/app_settings_service.dart';
import 'package:zai_m3e/services/local_storage_service.dart';
import 'package:zai_m3e/services/novel_font_service.dart';

class SettingsController extends GetxController {
  final settings = AppSettingsService.instance;
  var imageCacheSize = "正在计算缓存...".obs;
  var novelCacheSize = "正在计算缓存...".obs;

  @override
  void onInit() {
    super.onInit();
    getImageCachedSize();
    getNovelCachedSize();
  }

  void getImageCachedSize() async {
    try {
      imageCacheSize.value = "正在计算缓存...";
      var bytes = await getCachedSizeBytes();
      imageCacheSize.value = "${(bytes / 1024 / 1024).toStringAsFixed(1)}MB";
    } catch (e) {
      imageCacheSize.value = "缓存计算失败";
    }
  }

  void getNovelCachedSize() async {
    try {
      novelCacheSize.value = "正在计算缓存...";
      var bytes = await LocalStorageService.instance.getNovelCacheSize();
      novelCacheSize.value = "${(bytes / 1024 / 1024).toStringAsFixed(1)}MB";
    } catch (e) {
      novelCacheSize.value = "缓存计算失败";
    }
  }

  void cleanImageCache() async {
    var result = await clearDiskCachedImages();
    if (!result) {
      SmartDialog.showToast("清除失败");
    }
    getImageCachedSize();
  }

  void cleanNovelCache() async {
    var result = await LocalStorageService.instance.cleanNovelCacheSize();
    if (!result) {
      SmartDialog.showToast("清除失败");
    }
    getNovelCachedSize();
  }

  void setDownloadComicTask() {
    final values = [0, 1, 2, 3, 4, 5];
    DialogUtils.showAppDialog(
      Builder(
        builder: (context) {
          final colorScheme = Theme.of(context).colorScheme;
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: AppStyle.radius28),
            title: const Text("漫画最大任务数"),
            contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            content: M3ESegmentedColumn(
              outerRadius: 20,
              innerRadius: 4,
              gap: 3,
              padding: EdgeInsets.zero,
              onTap: (idx) {
                Get.back();
                settings.setDownloadComicTaskCount(values[idx]);
              },
              children: values.map((e) {
                final selected = settings.downloadComicTaskCount.value == e;
                return M3EListItem(
                  headline: Text(e == 0 ? "无限制" : "$e个"),
                  trailing: selected
                      ? Icon(Icons.check_circle, color: colorScheme.primary)
                      : Icon(Icons.radio_button_unchecked,
                          color: colorScheme.onSurfaceVariant),
                );
              }).toList(),
            ),
          );
        },
      ),
    );
  }

  void setDownloadNovelTask() {
    final values = [0, 1, 2, 3, 4, 5];
    DialogUtils.showAppDialog(
      Builder(
        builder: (context) {
          final colorScheme = Theme.of(context).colorScheme;
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: AppStyle.radius28),
            title: const Text("小说最大任务数"),
            contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            content: M3ESegmentedColumn(
              outerRadius: 20,
              innerRadius: 4,
              gap: 3,
              padding: EdgeInsets.zero,
              onTap: (idx) {
                Get.back();
                settings.setDownloadNovelTaskCount(values[idx]);
              },
              children: values.map((e) {
                final selected = settings.downloadNovelTaskCount.value == e;
                return M3EListItem(
                  headline: Text(e == 0 ? "无限制" : "$e个"),
                  trailing: selected
                      ? Icon(Icons.check_circle, color: colorScheme.primary)
                      : Icon(Icons.radio_button_unchecked,
                          color: colorScheme.onSurfaceVariant),
                );
              }).toList(),
            ),
          );
        },
      ),
    );
  }

  Future<void> pickNovelReaderFont() async {
    try {
      final path = await NovelFontService.instance.pickAndInstallFont(
        existingFontPaths: settings.novelReaderFontPaths,
      );
      if (path != null) {
        await settings.addNovelReaderFontPath(path);
      }
    } catch (e) {
      SmartDialog.showToast(e.toString());
    }
  }

  void showNovelReaderFontDialog() {
    DialogUtils.showAppDialog(
      Builder(
        builder: (context) {
          final colorScheme = Theme.of(context).colorScheme;
          return Obx(
            () => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: AppStyle.radius28),
              title: const Text("选择字体"),
              contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    M3ESegmentedColumn(
                      outerRadius: 20,
                      innerRadius: 4,
                      gap: 3,
                      padding: EdgeInsets.zero,
                      children: [
                        ListTile(
                          title: const Text("系统默认"),
                          trailing: settings.novelReaderFontPath.value.isEmpty
                              ? Icon(Icons.check_circle,
                                  color: colorScheme.primary)
                              : Icon(Icons.radio_button_unchecked,
                                  color: colorScheme.onSurfaceVariant),
                          onTap: () async {
                            Get.back();
                            await settings.setNovelReaderFontPath('');
                          },
                        ),
                        ...settings.novelReaderFontPaths.map((path) {
                          final selected =
                              settings.novelReaderFontPath.value == path;
                          return ListTile(
                            title: Text(
                                NovelFontService.instance.getFontName(path)),
                            leading: selected
                                ? Icon(Icons.check_circle,
                                    color: colorScheme.primary)
                                : Icon(Icons.radio_button_unchecked,
                                    color: colorScheme.onSurfaceVariant),
                            trailing: IconButton(
                              tooltip: "删除字体",
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => deleteNovelReaderFont(path),
                            ),
                            onTap: () async {
                              Get.back();
                              await settings.setNovelReaderFontPath(path);
                            },
                          );
                        }),
                      ],
                    ),
                    AppStyle.vGap12,
                    SizedBox(
                      width: double.infinity,
                      child: M3EButton.icon(
                        style: M3EButtonStyle.tonal,
                        size: M3EButtonSize.sm,
                        onPressed: () async {
                          Get.back();
                          await pickNovelReaderFont();
                        },
                        icon: const Icon(Icons.add),
                        label: const Text("导入字体"),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> deleteNovelReaderFont(String path) async {
    final fontName = NovelFontService.instance.getFontName(path);
    final result = await DialogUtils.showAlertDialog(
      "删除后需要重新导入才能再次使用。",
      title: "删除字体「$fontName」？",
      confirm: "删除",
    );
    if (!result) {
      return;
    }
    try {
      await settings.deleteNovelReaderFontPath(path);
      SmartDialog.showToast("删除成功");
    } catch (e) {
      SmartDialog.showToast(e.toString());
    }
  }
}
