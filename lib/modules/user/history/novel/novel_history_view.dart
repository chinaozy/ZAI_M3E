import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/utils.dart';
import 'package:zai_m3e/models/user/novel_history_model.dart';
import 'package:zai_m3e/modules/user/history/novel/novel_history_controller.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/widgets/keep_alive_wrapper.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/page_list_view.dart';
import 'package:get/get.dart';

class NovelHistoryView extends StatelessWidget {
  final NovelHistoryController controller;
  NovelHistoryView({super.key})
      : controller = Get.put(NovelHistoryController());

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return KeepAliveWrapper(
      child: PageListView(
        pageController: controller,
        firstRefresh: true,
        loadMore: true,
        separatorBuilder: (context, i) => Divider(
          endIndent: 16,
          indent: 16,
          color: cs.outlineVariant,
          height: 1,
        ),
        itemBuilder: (context, i) {
          var item = controller.list[i];
          return buildItem(item, cs, tt);
        },
      ),
    );
  }

  Widget buildItem(UserNovelHistoryModel item, ColorScheme cs, TextTheme tt) {
    return InkWell(
      onTap: () {
        AppNavigator.toNovelDetail(item.lnovelId);
      },
      child: Container(
        padding: AppStyle.edgeInsetsA12,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            NetImage(
              item.cover,
              width: 80,
              height: 110,
              borderRadius: 10,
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
                    style: tt.titleSmall,
                  ),
                  AppStyle.vGap4,
                  Text(
                      "看到${item.volumeName} ${item.chapterName} ${item.record}页",
                      style:
                          tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
                  AppStyle.vGap4,
                  Text("观看于${Utils.formatTimestamp(item.viewingTime ?? 0)}",
                      style:
                          tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
