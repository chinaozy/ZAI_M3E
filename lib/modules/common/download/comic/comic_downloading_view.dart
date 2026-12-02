import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/models/db/download_status.dart';
import 'package:zai_m3e/services/app_settings_service.dart';
import 'package:zai_m3e/services/comic_download_service.dart';
import 'package:zai_m3e/services/download_task/comic_downloader.dart';
import 'package:zai_m3e/widgets/shadow_card.dart';
import 'package:zai_m3e/widgets/status/app_empty_widget.dart';

class ComicDownloadingView extends StatelessWidget {
  const ComicDownloadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Obx(
          () => Stack(
            children: [
              ListView.separated(
                padding: EdgeInsets.fromLTRB(
                    12, 8, 12, 96 + AppStyle.bottomBarHeight),
                itemCount: ComicDownloadService.instance.taskQueues.length,
                separatorBuilder: (_, i) => AppStyle.vGap8,
                itemBuilder: (_, i) {
                  var task = ComicDownloadService.instance.taskQueues[i];
                  return buildItem(context, task);
                },
              ),
              Offstage(
                offstage: ComicDownloadService.instance.taskQueues.isNotEmpty,
                child: const AppEmptyWidget(),
              ),
            ],
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 16 + AppStyle.bottomBarHeight,
          child: Center(
            child: M3EHorizontalFloatingToolbar(
              expanded: true,
              content: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  M3EButton.icon(
                    style: M3EButtonStyle.text,
                    size: M3EButtonSize.sm,
                    onPressed: ComicDownloadService.instance.pauseAll,
                    icon: const Icon(Remix.pause_line, size: 18),
                    label: const Text("暂停全部"),
                  ),
                  M3EButton.icon(
                    style: M3EButtonStyle.filled,
                    size: M3EButtonSize.sm,
                    onPressed: ComicDownloadService.instance.resumeAll,
                    icon: const Icon(Remix.download_line, size: 18),
                    label: const Text("开始全部"),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget buildItem(BuildContext context, ComicDownloader task) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final eInkMode = AppSettingsService.instance.eInkMode.value;
    return Obx(
      () {
        final progress = task.info.value.total > 0
            ? (task.info.value.index + 1) / task.info.value.total
            : 0.0;
        final isDownloading = task.status == DownloadStatus.downloading;
        return ShadowCard(
          radius: 16,
          child: Padding(
            padding: AppStyle.edgeInsetsA12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  "${task.info.value.volumeName} - ${task.info.value.chapterName}",
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  task.info.value.comicName,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                AppStyle.vGap8,
                Row(
                  children: [
                    Expanded(
                      child: M3ELinearWavyProgressIndicator(
                        value: progress.clamp(0.0, 1.0),
                        amplitude: (isDownloading && !eInkMode)
                            ? null
                            : (_) => 0.0,
                      ),
                    ),
                    AppStyle.hGap12,
                    Text(
                      "${task.info.value.index + 1}/${task.info.value.total}",
                      style: textTheme.labelMedium?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                AppStyle.vGap8,
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        parseStatus(task.info.value.status),
                        style: textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        buildButton(
                          icon: Icons.refresh_rounded,
                          text: "重试",
                          visible: task.status == DownloadStatus.error ||
                              task.status == DownloadStatus.errorLoad,
                          onPressed: task.retry,
                        ),
                        buildButton(
                          icon: Icons.play_arrow_rounded,
                          visible: task.status == DownloadStatus.wait ||
                              task.status == DownloadStatus.pauseCellular,
                          text: "开始",
                          onPressed: task.start,
                        ),
                        buildButton(
                          icon: Icons.play_arrow_rounded,
                          visible: task.status == DownloadStatus.pause,
                          text: "继续",
                          onPressed: task.resume,
                        ),
                        buildButton(
                          icon: Icons.pause_rounded,
                          visible: task.status == DownloadStatus.downloading,
                          text: "暂停",
                          onPressed: task.pause,
                        ),
                        buildButton(
                          icon: Icons.cancel_outlined,
                          text: "取消",
                          onPressed: task.cancel,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String parseStatus(DownloadStatus status) {
    switch (status) {
      case DownloadStatus.cancel:
        return "已取消";
      case DownloadStatus.complete:
        return "已完成";
      case DownloadStatus.downloading:
        return "下载中";
      case DownloadStatus.error:
        return "下载失败";
      case DownloadStatus.errorLoad:
        return "无法读取信息";
      case DownloadStatus.loadding:
        return "读取信息中";
      case DownloadStatus.pause:
        return "暂停中";
      case DownloadStatus.pauseCellular:
        return "等待Wi-Fi";
      case DownloadStatus.wait:
        return "等待下载";
      case DownloadStatus.waitNetwork:
        return "等待网络连接";
      default:
        return status.toString();
    }
  }

  Widget buildButton({
    required String text,
    required IconData icon,
    Function()? onPressed,
    bool visible = true,
  }) {
    return Visibility(
      visible: visible,
      child: Padding(
        padding: AppStyle.edgeInsetsL4,
        child: M3EButton.icon(
          style: M3EButtonStyle.tonal,
          size: M3EButtonSize.xs,
          onPressed: onPressed,
          icon: Icon(icon, size: 15),
          label: Text(text),
        ),
      ),
    );
  }
}
