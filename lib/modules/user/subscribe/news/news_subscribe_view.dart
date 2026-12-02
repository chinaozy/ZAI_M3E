import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/utils.dart';
import 'package:zai_m3e/modules/user/subscribe/news/news_subscribe_controller.dart';
import 'package:zai_m3e/routes/app_navigator.dart';

import 'package:zai_m3e/widgets/keep_alive_wrapper.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/page_list_view.dart';
import 'package:zai_m3e/widgets/shadow_card.dart';
import 'package:get/get.dart';

class NewsSubscribeView extends StatelessWidget {
  final NewsSubscribeController controller;
  NewsSubscribeView({super.key})
      : controller = Get.put(NewsSubscribeController());

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return KeepAliveWrapper(
      child: PageListView(
        pageController: controller,
        padding: AppStyle.edgeInsetsA12,
        firstRefresh: true,
        separatorBuilder: (context, i) => AppStyle.vGap8,
        itemBuilder: (context, i) {
          var item = controller.list[i];
          return ShadowCard(
            radius: 16,
            color: cs.surfaceContainerLow,
            onTap: () {
              AppNavigator.toNewsDetail(
                newsId: item.subId.toInt(),
                title: item.title,
                url: item.pageUrl,
              );
            },
            child: Padding(
              padding: AppStyle.edgeInsetsA12,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  NetImage(
                    item.rowPicUrl,
                    width: 100,
                    height: 62,
                    borderRadius: 12,
                  ),
                  AppStyle.hGap12,
                  Expanded(
                    child: SizedBox(
                      height: 62,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              item.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: tt.titleSmall?.copyWith(
                                color: cs.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              Text(
                                "收藏于${Utils.formatTimestamp(item.subTime.toInt())}",
                                style: tt.labelSmall?.copyWith(
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                              Row(
                                children: <Widget>[
                                  Icon(
                                    Icons.thumb_up,
                                    size: 12.0,
                                    color: cs.onSurfaceVariant,
                                  ),
                                  AppStyle.hGap4,
                                  Text(
                                    item.moodAmount.toString(),
                                    style: tt.labelSmall?.copyWith(
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                  AppStyle.hGap8,
                                  Icon(
                                    Icons.chat,
                                    size: 12.0,
                                    color: cs.onSurfaceVariant,
                                  ),
                                  AppStyle.hGap4,
                                  Text(
                                    item.commentAmount.toString(),
                                    style: tt.labelSmall?.copyWith(
                                      color: cs.onSurfaceVariant,
                                    ),
                                  )
                                ],
                              )
                            ],
                          )
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
