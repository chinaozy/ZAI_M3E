import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/utils.dart';
import 'package:zai_m3e/models/db/novel_history.dart';
import 'package:zai_m3e/modules/user/local_history/novel/novel_history_controller.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/widgets/info_icon_row.dart';
import 'package:zai_m3e/widgets/keep_alive_wrapper.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/page_list_view.dart';
import 'package:zai_m3e/widgets/shadow_card.dart';
import 'package:get/get.dart';

class LocalNovelHistoryView extends StatelessWidget {
  final LocalNovelHistoryController controller;
  LocalNovelHistoryView({super.key})
      : controller = Get.put(LocalNovelHistoryController());

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return KeepAliveWrapper(
      child: PageListView(
        pageController: controller,
        padding: AppStyle.edgeInsetsH12.copyWith(top: 6, bottom: 16),
        firstRefresh: true,
        loadMore: false,
        separatorBuilder: (context, i) => AppStyle.vGap8,
        itemBuilder: (context, i) {
          var item = controller.list[i];
          return buildItem(item, cs, tt);
        },
      ),
    );
  }

  Widget buildItem(NovelHistory item, ColorScheme cs, TextTheme tt) {
    return ShadowCard(
      onTap: () {
        AppNavigator.toNovelDetail(item.novelId);
      },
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
                  AppStyle.vGap4,
                  InfoIconRow(
                    icon: Remix.book_open_line,
                    text: "看到${item.volumeName} ${item.chapterName}",
                    textStyle:
                        tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  AppStyle.vGap4,
                  InfoIconRow(
                    icon: Remix.time_line,
                    iconSize: 13,
                    text:
                        "观看于${Utils.formatTimestampMS(item.updateTime.millisecondsSinceEpoch)}",
                    textStyle: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
