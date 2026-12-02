import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/modules/user/history/comic/comic_history_view.dart';
import 'package:zai_m3e/modules/user/history/novel/novel_history_view.dart';
import 'package:zai_m3e/modules/user/local_history/local_history_controller.dart';
import 'package:zai_m3e/widgets/m3e_pill_tab_bar.dart';
import 'package:get/get.dart';

class LocalHistoryPage extends StatelessWidget {
  final LocalHistoryController controller;
  final int type;
  LocalHistoryPage({this.type = 0, super.key})
      : controller = Get.put(
          LocalHistoryController(type),
          tag: DateTime.now().millisecondsSinceEpoch.toString(),
        );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: M3EPillTabBar(
          controller: controller.tabController,
          tabs: const [
            Tab(text: "漫画记录"),
            Tab(text: "小说记录"),
          ],
        ),
      ),
      body: TabBarView(
        controller: controller.tabController,
        children: [
          ComicHistoryView(),
          NovelHistoryView(),
        ],
      ),
    );
  }
}
