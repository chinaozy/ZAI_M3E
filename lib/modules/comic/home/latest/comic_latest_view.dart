import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_constant.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/utils.dart';
import 'package:zai_m3e/models/comic/update_item_model.dart';
import 'package:zai_m3e/modules/comic/home/latest/comic_latest_controller.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/services/user_service.dart';
import 'package:zai_m3e/widgets/keep_alive_wrapper.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/page_list_view.dart';
import 'package:zai_m3e/widgets/shadow_card.dart';

class ComicLatestView extends StatelessWidget {
  final ComicLatestController controller;
  ComicLatestView({super.key}) : controller = Get.put(ComicLatestController());

  @override
  Widget build(BuildContext context) {
    return KeepAliveWrapper(
      child: PageListView(
        pageController: controller,
        padding: AppStyle.edgeInsetsH12.copyWith(top: 6, bottom: 16),
        firstRefresh: true,
        showPageLoadding: false,
        separatorBuilder: (context, i) => AppStyle.vGap8,
        itemBuilder: (context, i) {
          var item = controller.list[i];
          return buildItem(context, item);
        },
      ),
    );
  }

  Widget buildItem(BuildContext context, ComicUpdateItemModel item) {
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
            NetImage(
              item.cover ?? '',
              width: 82,
              height: 112,
              borderRadius: 12,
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
                    item.types ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.lastUpdateChapterName ?? '',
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
