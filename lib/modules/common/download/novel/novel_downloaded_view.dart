import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/routes/app_navigator.dart';

import 'package:zai_m3e/services/novel_download_service.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/status/app_empty_widget.dart';
import 'package:get/get.dart';

class NovelDownloadedView extends StatelessWidget {
  const NovelDownloadedView({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Obx(
      () => Stack(
        children: [
          M3EPullToRefreshIndicator(
            onRefresh: () async {
              NovelDownloadService.instance.updateDownlaoded();
            },
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: NovelDownloadService.instance.downloaded.length,
              separatorBuilder: (_, i) => Divider(
                endIndent: 16,
                indent: 16,
                color: cs.outlineVariant,
                height: 1,
              ),
              itemBuilder: (_, i) {
                var item = NovelDownloadService.instance.downloaded[i];
                return buildItem(item, cs, tt);
              },
            ),
          ),
          Offstage(
            offstage: NovelDownloadService.instance.downloaded.isNotEmpty,
            child: AppEmptyWidget(
              onRefresh: () {
                NovelDownloadService.instance.updateDownlaoded();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget buildItem(
      NovelDownloadedItem item, ColorScheme cs, TextTheme tt) {
    return InkWell(
      onTap: () {
        AppNavigator.toNovelDownloadDetail(item);
      },
      child: Container(
        padding: AppStyle.edgeInsetsA12,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            NetImage(
              item.novelCover,
              width: 60,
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
                    "已下载${item.chapterCount}章",
                    style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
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
