import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/models/user/subscribe_comic_model.dart';
import 'package:zai_m3e/modules/user/subscribe/comic/comic_subscribe_controller.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/widgets/keep_alive_wrapper.dart';
import 'package:zai_m3e/widgets/m3e_menu_utils.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/page_grid_view.dart';
import 'package:zai_m3e/widgets/shadow_card.dart';

class ComicSubscribeView extends StatelessWidget {
  final ComicSubscribeController controller;
  ComicSubscribeView({super.key})
      : controller = Get.put(ComicSubscribeController());

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return KeepAliveWrapper(
      child: Stack(
        children: [
          Column(
            children: [
              Padding(
                padding: AppStyle.edgeInsetsH12.copyWith(top: 0, bottom: 8),
                child: Obx(
                  () => Row(
                    children: [
                      buildFilter(
                        context,
                        // ignore: invalid_use_of_protected_member
                        types: controller.letters,
                        value: controller.letter.value,
                        onSelected: (e) {
                          controller.letter.value = e;
                          controller.refreshData();
                        },
                      ),
                      AppStyle.hGap8,
                      buildFilter(
                        context,
                        types: controller.types,
                        value: controller.type.value,
                        onSelected: (e) {
                          controller.type.value = e;
                          controller.refreshData();
                        },
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: LayoutBuilder(builder: (context, constraints) {
                  var count = constraints.maxWidth ~/ 160;
                  if (count < 3) count = 3;
                  return PageGridView(
                    pageController: controller,
                    firstRefresh: true,
                    crossAxisCount: count,
                    padding: EdgeInsets.fromLTRB(
                      12,
                      4,
                      12,
                      16 + AppStyle.bottomBarHeight,
                    ),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    itemBuilder: (context, i) {
                      var item = controller.list[i];
                      return buildItem(context, item);
                    },
                  );
                }),
              ),
            ],
          ),
          Obx(
            () => Offstage(
              offstage: !controller.editMode.value,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    16 + AppStyle.bottomBarHeight,
                  ),
                  child: M3EHorizontalFloatingToolbar(
                    expanded: true,
                    content: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        M3EButton.icon(
                          style: M3EButtonStyle.text,
                          size: M3EButtonSize.sm,
                          onPressed: controller.addFavorite,
                          icon: const Icon(Remix.star_line, size: 18),
                          label: const Text("添加收藏"),
                        ),
                        M3EButton.icon(
                          style: M3EButtonStyle.text,
                          size: M3EButtonSize.sm,
                          onPressed: controller.cancelSub,
                          icon: Icon(
                            Remix.heart_line,
                            size: 18,
                            color: cs.error,
                          ),
                          label: Text(
                            "取消订阅",
                            style: TextStyle(color: cs.error),
                          ),
                        ),
                        M3EButton.icon(
                          style: M3EButtonStyle.text,
                          size: M3EButtonSize.sm,
                          onPressed: controller.cancelEdit,
                          icon: const Icon(Remix.close_line, size: 18),
                          label: const Text("取消"),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildItem(BuildContext context, UserSubscribeComicItemModel item) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final isSerial = item.status == "连载中";
    return ShadowCard(
      onTap: () {
        if (controller.editMode.value) {
          item.isChecked.value = !item.isChecked.value;
          return;
        }
        item.hasNew.value = false;
        AppNavigator.toComicDetail(item.id);
      },
      onLongPress: () {
        if (controller.editMode.value) {
          return;
        }

        item.isChecked.value = true;
        controller.editMode.value = true;
      },
      radius: 16,
      color: cs.surfaceContainerLow,
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  AspectRatio(
                    aspectRatio: 27 / 36,
                    child: NetImage(
                      item.cover,
                      borderRadius: 12,
                    ),
                  ),
                  Positioned(
                    left: 6,
                    bottom: 6,
                    child: Container(
                      decoration: BoxDecoration(
                        color: (isSerial
                                ? cs.primaryContainer
                                : cs.tertiaryContainer)
                            .withValues(alpha: 0.92),
                        borderRadius: AppStyle.radiusFull,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      child: Text(
                        item.status,
                        style: tt.labelSmall?.copyWith(
                          color: isSerial
                              ? cs.onPrimaryContainer
                              : cs.onTertiaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 6,
                    top: 6,
                    child: Obx(
                      () => Visibility(
                        visible: item.hasNew.value,
                        child: Container(
                          decoration: BoxDecoration(
                            color: cs.error,
                            borderRadius: AppStyle.radiusFull,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          child: Text(
                            "新",
                            style: tt.labelSmall?.copyWith(
                              color: cs.onError,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              AppStyle.vGap8,
              Padding(
                padding: AppStyle.edgeInsetsH8,
                child: Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.titleSmall?.copyWith(
                    color: cs.onSurface,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
              ),
              AppStyle.vGap4,
              Padding(
                padding: AppStyle.edgeInsetsH8,
                child: Text(
                  "更新 ${item.lastUpdateChapterName}",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.labelSmall?.copyWith(
                    color: cs.onSurfaceVariant,
                    height: 1.2,
                  ),
                ),
              ),
              AppStyle.vGap8,
            ],
          ),
          Obx(
            () => Positioned(
              right: 2,
              top: 2,
              child: Offstage(
                offstage: !controller.editMode.value,
                child: Checkbox(
                  value: item.isChecked.value,
                  onChanged: (e) {
                    item.isChecked.value = e!;
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildFilter(
    BuildContext context, {
    required Map types,
    required dynamic value,
    required Function(dynamic) onSelected,
  }) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final labels = types.values.map((e) => e.toString());
    return Expanded(
      child: M3EPopupMenuButton<dynamic>(
        onSelected: onSelected,
        style: compactMenuStyle(context, labels, isCheckable: true),
        triggerStyle: M3EButtonStyle.tonal,
        triggerDecoration: M3EButtonDecoration(
          backgroundColor: WidgetStatePropertyAll(cs.surfaceContainerHigh),
          foregroundColor: WidgetStatePropertyAll(cs.onSurface),
        ),
        itemBuilder: (c) => types.keys
            .map(
              (k) => M3ECheckedPopupMenuItem<dynamic>(
                value: k,
                checked: k == value,
                child: Text(types[k]?.toString() ?? ""),
              ),
            )
            .toList(),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Flexible(
              child: Text(
                types[value]?.toString() ?? "",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tt.labelLarge,
              ),
            ),
            const Icon(Icons.arrow_drop_down, size: 18),
          ],
        ),
      ),
    );
  }
}
