import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/dialog_utils.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/services/novel_download_service.dart';
import 'package:zai_m3e/widgets/info_icon_row.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/shadow_card.dart';
import 'package:zai_m3e/widgets/status/app_empty_widget.dart';

class NovelDownloadedView extends StatefulWidget {
  const NovelDownloadedView({super.key});

  @override
  State<NovelDownloadedView> createState() => _NovelDownloadedViewState();
}

class _NovelDownloadedViewState extends State<NovelDownloadedView> {
  bool _editMode = false;
  final Set<int> _selectedIds = <int>{};

  void _enterEditMode(int novelId) {
    setState(() {
      _editMode = true;
      _selectedIds.add(novelId);
    });
  }

  void _toggleSelect(int novelId) {
    setState(() {
      if (!_selectedIds.remove(novelId)) {
        _selectedIds.add(novelId);
      }
    });
  }

  void _exitEditMode() {
    setState(() {
      _editMode = false;
      _selectedIds.clear();
    });
  }

  void _selectAllOrClear() {
    final allIds =
        NovelDownloadService.instance.downloaded.map((e) => e.novelId).toSet();
    setState(() {
      if (allIds.isNotEmpty && _selectedIds.containsAll(allIds)) {
        _selectedIds.clear();
      } else {
        _selectedIds
          ..clear()
          ..addAll(allIds);
      }
    });
  }

  Future<void> _deleteSelected() async {
    final targets = NovelDownloadService.instance.downloaded
        .where((e) => _selectedIds.contains(e.novelId))
        .map((e) => e.novelId)
        .toList();
    if (targets.isEmpty) {
      SmartDialog.showToast("请先选择要删除的轻小说");
      return;
    }
    final confirmed = await DialogUtils.showAlertDialog(
      "确定要删除选中的 ${targets.length} 部已下载轻小说吗?",
      title: "批量删除",
    );
    if (!confirmed) return;
    for (final novelId in targets) {
      await NovelDownloadService.instance.deleteNovel(novelId);
    }
    if (!mounted) return;
    _exitEditMode();
    SmartDialog.showToast("删除成功");
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return PopScope(
      canPop: !_editMode,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _editMode) {
          _exitEditMode();
        }
      },
      child: Obx(() {
        final items = NovelDownloadService.instance.downloaded;
        final validIds = items.map((e) => e.novelId).toSet();
        _selectedIds.removeWhere((id) => !validIds.contains(id));
        final editing = _editMode && items.isNotEmpty;

        return Stack(
          children: [
            M3EPullToRefreshIndicator(
              onRefresh: () async {
                NovelDownloadService.instance.updateDownlaoded();
              },
              child: ListView.separated(
                padding: AppStyle.edgeInsetsH12.copyWith(
                  top: 6,
                  bottom: editing ? 96 + AppStyle.bottomBarHeight : 16,
                ),
                itemCount: items.length,
                separatorBuilder: (_, _) => AppStyle.vGap8,
                itemBuilder: (_, i) {
                  var item = items[i];
                  return buildItem(item, cs, tt, editing: editing);
                },
              ),
            ),
            Offstage(
              offstage: items.isNotEmpty,
              child: AppEmptyWidget(
                onRefresh: () {
                  NovelDownloadService.instance.updateDownlaoded();
                },
              ),
            ),
            if (editing)
              Positioned(
                left: 16,
                right: 16,
                bottom: 16 + AppStyle.bottomBarHeight,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: M3EHorizontalFloatingToolbar(
                      expanded: true,
                      content: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          M3EButton.icon(
                            style: M3EButtonStyle.text,
                            size: M3EButtonSize.sm,
                            onPressed: _selectAllOrClear,
                            icon: Icon(
                              validIds.isNotEmpty &&
                                      _selectedIds.containsAll(validIds)
                              ? Remix.checkbox_blank_line
                              : Remix.checkbox_line, size: 18
                            ),
                            label: Text(
                              validIds.isNotEmpty &&
                                      _selectedIds.containsAll(validIds)
                                  ? "全不选"
                                  : "全选",
                            ),
                          ),
                          M3EButton.icon(
                            style: M3EButtonStyle.text,
                            size: M3EButtonSize.sm,
                            onPressed: _deleteSelected,
                            icon: Icon(
                              Remix.delete_bin_line,
                              size: 18,
                              color: cs.error,
                            ),
                            label: Text(
                              "删除(${_selectedIds.length})",
                              style: TextStyle(color: cs.error),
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
    NovelDownloadedItem item,
    ColorScheme cs,
    TextTheme tt, {
    required bool editing,
  }) {
    final meta = item.metadata;
    final authors = meta?.authors.join(" / ") ?? "";
    final tags = meta?.types.join(" / ") ?? "";
    final selected = _selectedIds.contains(item.novelId);
    return ShadowCard(
      color:
          editing && selected ? cs.primaryContainer.withValues(alpha: 0.45) : null,
      onTap: editing
          ? () => _toggleSelect(item.novelId)
          : () => AppNavigator.toNovelDownloadDetail(item),
      onLongPress: editing ? null : () => _enterEditMode(item.novelId),
      child: Padding(
        padding: AppStyle.edgeInsetsA12,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            NetImage(
              item.novelCover,
              width: 80,
              height: 110,
              borderRadius: 12,
            ),
            AppStyle.hGap12,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    item.novelName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                  if (authors.isNotEmpty) ...[
                    AppStyle.vGap4,
                    InfoIconRow(
                      icon: Remix.user_smile_line,
                      iconSize: 15,
                      text: authors,
                      textStyle: tt.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                  if (tags.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    InfoIconRow(
                      icon: Remix.price_tag_3_line,
                      text: tags,
                      textStyle: tt.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                  AppStyle.vGap4,
                  InfoIconRow(
                    icon: Remix.download_2_line,
                    iconColor: cs.primary,
                    text: "已下载 ${item.chapterCount} 章",
                    textStyle: tt.bodySmall?.copyWith(
                      color: cs.primary,
                      fontWeight: FontWeight.w600,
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
                color: selected ? cs.primary : cs.onSurfaceVariant,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
