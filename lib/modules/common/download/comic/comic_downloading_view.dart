import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/dialog_utils.dart';
import 'package:zai_m3e/models/db/download_status.dart';
import 'package:zai_m3e/services/app_settings_service.dart';
import 'package:zai_m3e/services/comic_download_service.dart';
import 'package:zai_m3e/services/download_task/comic_downloader.dart';
import 'package:zai_m3e/widgets/shadow_card.dart';
import 'package:zai_m3e/widgets/status/app_empty_widget.dart';

class ComicDownloadingView extends StatefulWidget {
  const ComicDownloadingView({super.key});

  @override
  State<ComicDownloadingView> createState() => _ComicDownloadingViewState();
}

class _ComicDownloadingViewState extends State<ComicDownloadingView> {
  bool _editMode = false;
  final Set<String> _selectedTaskIds = <String>{};

  void _enterEditMode(String taskId) {
    setState(() {
      _editMode = true;
      _selectedTaskIds.add(taskId);
    });
  }

  void _toggleSelect(String taskId) {
    setState(() {
      if (!_selectedTaskIds.remove(taskId)) {
        _selectedTaskIds.add(taskId);
      }
    });
  }

  void _exitEditMode() {
    setState(() {
      _editMode = false;
      _selectedTaskIds.clear();
    });
  }

  void _selectAllOrClear() {
    final allIds = ComicDownloadService.instance.taskQueues
        .map((e) => e.info.value.taskId)
        .toSet();
    setState(() {
      if (allIds.isNotEmpty && _selectedTaskIds.containsAll(allIds)) {
        _selectedTaskIds.clear();
      } else {
        _selectedTaskIds
          ..clear()
          ..addAll(allIds);
      }
    });
  }

  List<ComicDownloader> _selectedTasks() {
    return ComicDownloadService.instance.taskQueues
        .where((e) => _selectedTaskIds.contains(e.info.value.taskId))
        .toList();
  }

  void _pauseSelected() {
    final tasks = _selectedTasks();
    if (tasks.isEmpty) {
      SmartDialog.showToast("请先选择下载任务");
      return;
    }
    for (final task in tasks) {
      if (task.status == DownloadStatus.downloading ||
          task.status == DownloadStatus.loadding ||
          task.status == DownloadStatus.wait ||
          task.status == DownloadStatus.waitNetwork ||
          task.status == DownloadStatus.pauseCellular) {
        task.pause();
      }
    }
  }

  void _resumeSelected() {
    final tasks = _selectedTasks();
    if (tasks.isEmpty) {
      SmartDialog.showToast("请先选择下载任务");
      return;
    }
    for (final task in tasks) {
      if (task.status == DownloadStatus.error ||
          task.status == DownloadStatus.errorLoad) {
        task.retry();
      } else if (task.status == DownloadStatus.pause) {
        task.resume();
      } else if (task.status == DownloadStatus.wait ||
          task.status == DownloadStatus.pauseCellular ||
          task.status == DownloadStatus.waitNetwork) {
        task.start();
      }
    }
  }

  Future<void> _cancelSelected() async {
    final tasks = _selectedTasks();
    if (tasks.isEmpty) {
      SmartDialog.showToast("请先选择需要取消的任务");
      return;
    }
    final confirmed = await DialogUtils.showAlertDialog(
      "确定要取消选中的 ${tasks.length} 个下载任务吗?",
      title: "批量取消任务",
    );
    if (!confirmed) return;
    for (final task in tasks) {
      await task.cancelWithoutConfirm();
    }
    if (!mounted) return;
    _exitEditMode();
    SmartDialog.showToast("已取消选中的下载任务");
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !_editMode,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _editMode) {
          _exitEditMode();
        }
      },
      child: Obx(() {
        final queues = ComicDownloadService.instance.taskQueues;
        final validIds = queues.map((e) => e.info.value.taskId).toSet();
        _selectedTaskIds.removeWhere((id) => !validIds.contains(id));
        final editing = _editMode && queues.isNotEmpty;

        return Stack(
          children: [
            ListView.separated(
              padding: EdgeInsets.fromLTRB(
                12,
                8,
                12,
                96 + AppStyle.bottomBarHeight,
              ),
              itemCount: queues.length,
              separatorBuilder: (_, _) => AppStyle.vGap8,
              itemBuilder: (_, i) {
                var task = queues[i];
                return buildItem(context, task, editing: editing);
              },
            ),
            Offstage(
              offstage: queues.isNotEmpty,
              child: const AppEmptyWidget(),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16 + AppStyle.bottomBarHeight,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: M3EHorizontalFloatingToolbar(
                    expanded: true,
                    content: !editing
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              M3EButton.icon(
                                style: M3EButtonStyle.text,
                                size: M3EButtonSize.sm,
                                onPressed:
                                    ComicDownloadService.instance.pauseAll,
                                icon: const Icon(Remix.pause_line, size: 18),
                                label: const Text("暂停全部"),
                              ),
                              M3EButton.icon(
                                style: M3EButtonStyle.filled,
                                size: M3EButtonSize.sm,
                                onPressed:
                                    ComicDownloadService.instance.resumeAll,
                                icon: const Icon(Remix.download_line, size: 18),
                                label: const Text("开始全部"),
                              ),
                            ],
                          )
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              M3EButton.icon(
                                style: M3EButtonStyle.text,
                                size: M3EButtonSize.sm,
                                onPressed: _selectAllOrClear,
                                icon: Icon(
                                  validIds.isNotEmpty &&
                                          _selectedTaskIds.containsAll(validIds)
                                  ? Remix.checkbox_blank_line
                                  : Remix.checkbox_line, size: 18
                                ),
                                label: Text(
                                  validIds.isNotEmpty &&
                                          _selectedTaskIds.containsAll(validIds)
                                      ? "全不选"
                                      : "全选",
                                ),
                              ),
                              M3EButton(
                                style: M3EButtonStyle.text,
                                size: M3EButtonSize.sm,
                                onPressed: _pauseSelected,
                                child: const Icon(Remix.pause_line, size: 18),
                              ),
                              M3EButton(
                                style: M3EButtonStyle.text,
                                size: M3EButtonSize.sm,
                                onPressed: _resumeSelected,
                                child: const Icon(Remix.play_line, size: 18),
                              ),
                              M3EButton.icon(
                                style: M3EButtonStyle.text,
                                size: M3EButtonSize.sm,
                                onPressed: _cancelSelected,
                                icon: Icon(
                                  Remix.delete_bin_line,
                                  size: 18,
                                  color: colorScheme.error,
                                ),
                                label: Text(
                                  "删除(${_selectedTaskIds.length})",
                                  style: TextStyle(color: colorScheme.error),
                                ),
                              ),
                              M3EButton(
                                style: M3EButtonStyle.text,
                                size: M3EButtonSize.sm,
                                onPressed: _exitEditMode,
                                child: const Icon(Remix.close_line, size: 18),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget buildItem(
    BuildContext context,
    ComicDownloader task, {
    required bool editing,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final eInkMode = AppSettingsService.instance.eInkMode.value;
    return Obx(() {
      final info = task.info.value;
      final progress = info.total > 0 ? (info.index + 1) / info.total : 0.0;
      final isDownloading = task.status == DownloadStatus.downloading;
      final selected = _selectedTaskIds.contains(info.taskId);
      return ShadowCard(
        radius: 16,
        color: editing && selected
            ? colorScheme.primaryContainer.withValues(alpha: 0.45)
            : null,
        onTap: editing ? () => _toggleSelect(info.taskId) : null,
        onLongPress: editing ? null : () => _enterEditMode(info.taskId),
        child: Padding(
          padding: AppStyle.edgeInsetsA12,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "${info.volumeName} - ${info.chapterName}",
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          info.comicName,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (editing) ...[
                    AppStyle.hGap8,
                    Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: selected
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
              AppStyle.vGap8,
              Row(
                children: [
                  Expanded(
                    child: M3ELinearWavyProgressIndicator(
                      value: progress.clamp(0.0, 1.0),
                      amplitude:
                          (isDownloading && !eInkMode) ? null : (_) => 0.0,
                    ),
                  ),
                  AppStyle.hGap12,
                  Text(
                    "${info.index + 1}/${info.total}",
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
                      parseStatus(info.status),
                      style: textTheme.labelMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (!editing)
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
    });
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
