import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/modules/common/download/novel/novel_downloaded_view.dart';
import 'package:zai_m3e/modules/common/download/novel/novel_downloading_view.dart';
import 'package:zai_m3e/services/novel_download_service.dart';
import 'package:zai_m3e/widgets/m3e_pill_tab_bar.dart';
import 'package:get/get.dart';

class NovelDownloadPage extends StatelessWidget {
  final int type;
  const NovelDownloadPage(this.type, {super.key});
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: type,
      child: Scaffold(
        appBar: AppBar(
          title: M3EPillTabBar(
            tabs: [
              const Tab(text: "已完成"),
              Obx(
                () => Tab(
                  text: NovelDownloadService.instance.taskQueues.isEmpty
                      ? "下载中"
                      : "下载中(${NovelDownloadService.instance.taskQueues.length})",
                ),
              ),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            NovelDownloadedView(),
            NovelDownloadingView(),
          ],
        ),
      ),
    );
  }
}
