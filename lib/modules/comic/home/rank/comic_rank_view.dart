import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_constant.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/utils.dart';
import 'package:zai_m3e/models/comic/rank_item_model.dart';
import 'package:zai_m3e/modules/comic/home/rank/comic_rank_controller.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/services/user_service.dart';
import 'package:zai_m3e/widgets/keep_alive_wrapper.dart';
import 'package:zai_m3e/widgets/m3e_menu_utils.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/page_list_view.dart';
import 'package:zai_m3e/widgets/shadow_card.dart';

class ComicRankView extends StatelessWidget {
  final ComicRankController controller;
  ComicRankView({super.key}) : controller = Get.put(ComicRankController());

  @override
  Widget build(BuildContext context) {
    return KeepAliveWrapper(
      child: Column(
        children: [
          Padding(
            padding: AppStyle.edgeInsetsH12.copyWith(top: 0, bottom: 8),
            child: Obx(
              () => Row(
                children: [
                  buildFilter(
                    context,
                    // ignore: invalid_use_of_protected_member
                    types: controller.tags.value,
                    value: controller.tag.value,
                    onSelected: (e) {
                      controller.tag.value = e;
                      controller.refreshData();
                    },
                  ),
                  AppStyle.hGap8,
                  buildFilter(
                    context,
                    types: controller.byTimes,
                    value: controller.byTime.value,
                    onSelected: (e) {
                      controller.byTime.value = e;
                      controller.refreshData();
                    },
                  ),
                  AppStyle.hGap8,
                  buildFilter(
                    context,
                    types: controller.rankTypes,
                    value: controller.rankType.value,
                    onSelected: (e) {
                      controller.rankType.value = e;
                      controller.refreshData();
                    },
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: PageListView(
              pageController: controller,
              padding: AppStyle.edgeInsetsH12.copyWith(bottom: 16),
              firstRefresh: true,
              showPageLoadding: false,
              separatorBuilder: (context, i) => AppStyle.vGap8,
              itemBuilder: (context, i) {
                var item = controller.list[i];
                return buildItem(context, item, i + 1);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget buildFilter(
    BuildContext context, {
    required Map<int, String> types,
    required int value,
    required Function(int) onSelected,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: M3EPopupMenuButton<int>(
        onSelected: onSelected,
        style: compactMenuStyle(context, types.values, isCheckable: true),
        triggerStyle: M3EButtonStyle.tonal,
        triggerDecoration: M3EButtonDecoration(
          backgroundColor: WidgetStatePropertyAll(colorScheme.surfaceContainerHigh),
          foregroundColor: WidgetStatePropertyAll(colorScheme.onSurface),
        ),
        itemBuilder: (menuContext) => types.entries
            .map(
              (entry) => M3ECheckedPopupMenuItem<int>(
                value: entry.key,
                checked: entry.key == value,
                child: Text(entry.value),
              ),
            )
            .toList(),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Flexible(
              child: Text(
                types[value] ?? "",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelLarge,
              ),
            ),
            const Icon(Icons.arrow_drop_down, size: 18),
          ],
        ),
      ),
    );
  }

  Widget buildItem(BuildContext context, ComicRankListItemModel item, int rank) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return ShadowCard(
      onTap: () {
        AppNavigator.toComicDetail(item.comicId.toInt());
      },
      child: Padding(
        padding: AppStyle.edgeInsetsA12,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Stack(
              children: [
                NetImage(
                  item.cover ?? '',
                  width: 82,
                  height: 112,
                  borderRadius: 12,
                ),
                Positioned(
                  left: 0,
                  top: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: rank <= 3
                          ? colorScheme.primary
                          : colorScheme.surfaceContainerHighest
                              .withValues(alpha: 0.9),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        bottomRight: Radius.circular(10),
                      ),
                    ),
                    child: Text(
                      '$rank',
                      style: textTheme.labelSmall?.copyWith(
                        color: rank <= 3
                            ? colorScheme.onPrimary
                            : colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            AppStyle.hGap12,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  AppStyle.vGap4,
                  Row(
                    children: [
                      Icon(
                        Remix.user_smile_line,
                        color: colorScheme.onSurfaceVariant,
                        size: 15,
                      ),
                      AppStyle.hGap4,
                      Expanded(
                        child: Text(
                          item.authors ?? "",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.types ?? '-',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.lastUpdateChapterName ?? '-',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    "更新于 ${Utils.formatTimestamp(item.lastUpdatetime ?? 0)}",
                    style: textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Obx(() {
              final subscribed = UserService.instance.subscribedComicIds
                  .contains(item.comicId.toInt());
              return subscribed
                  ? IconButton.filledTonal(
                      icon: Icon(Remix.heart_fill, color: colorScheme.primary),
                      onPressed: () {
                        UserService.instance.cancelSubscribe(
                          [item.comicId.toInt()],
                          AppConstant.kTypeComic,
                        );
                      },
                    )
                  : IconButton(
                      icon: Icon(
                        Remix.heart_line,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      onPressed: () {
                        UserService.instance.addSubscribe(
                          [item.comicId.toInt()],
                          AppConstant.kTypeComic,
                        );
                      },
                    );
            }),
          ],
        ),
      ),
    );
  }
}
