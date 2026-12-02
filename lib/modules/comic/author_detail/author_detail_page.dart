import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_constant.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/models/comic/author_model.dart';
import 'package:zai_m3e/modules/comic/author_detail/author_detail_controller.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/services/user_service.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/page_list_view.dart';
import 'package:zai_m3e/widgets/shadow_card.dart';

class ComicAuthorDetailPage extends StatelessWidget {
  final int id;
  final ComicAuthorDetailController controller;
  ComicAuthorDetailPage(this.id, {super.key})
      : controller = Get.put(
          ComicAuthorDetailController(id),
          tag: "$id",
        );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Obx(
          () => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              M3EContainer(
                Shapes.c9SidedCookie,
                width: 34,
                height: 34,
                child: NetImage(
                  controller.authorInfo.value?.cover ?? "",
                  width: 34,
                  height: 34,
                ),
              ),
              AppStyle.hGap8,
              Flexible(
                child: Text(
                  controller.authorInfo.value?.nickname ?? "作者",
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        actions: [
          Padding(
            padding: AppStyle.edgeInsetsR8,
            child: M3EButton.icon(
              style: M3EButtonStyle.tonal,
              size: M3EButtonSize.xs,
              onPressed: controller.subscribeAll,
              icon: const Icon(Remix.heart_line, size: 16),
              label: const Text("全部订阅"),
            ),
          ),
        ],
      ),
      body: PageListView(
        pageController: controller,
        firstRefresh: true,
        padding: AppStyle.edgeInsetsA12,
        separatorBuilder: (context, i) => AppStyle.vGap8,
        itemBuilder: (context, i) {
          var item = controller.list[i];
          return buildItem(context, item);
        },
      ),
    );
  }

  Widget buildItem(BuildContext context, ComicAuthorComicModel item) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return ShadowCard(
      onTap: () {
        AppNavigator.toComicDetail(item.id);
      },
      child: Padding(
        padding: AppStyle.edgeInsetsA12,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            NetImage(
              item.cover,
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
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  AppStyle.vGap8,
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.secondaryContainer,
                      borderRadius: AppStyle.radiusFull,
                    ),
                    child: Text(
                      item.status,
                      style: textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Obx(() {
              final subscribed =
                  UserService.instance.subscribedComicIds.contains(item.id);
              return subscribed
                  ? IconButton.filledTonal(
                      icon: Icon(Remix.heart_fill, color: colorScheme.primary),
                      onPressed: () {
                        UserService.instance.cancelSubscribe(
                          [item.id],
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
                          [item.id],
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
