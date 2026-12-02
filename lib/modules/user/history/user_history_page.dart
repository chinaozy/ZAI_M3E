import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/modules/user/history/comic/comic_history_view.dart';
import 'package:zai_m3e/modules/user/history/novel/novel_history_view.dart';
import 'package:zai_m3e/modules/user/history/user_history_controller.dart';
import 'package:zai_m3e/widgets/m3e_pill_tab_bar.dart';
import 'package:get/get.dart';

class UserHistoryPage extends StatelessWidget {
  final UserHistoryController controller;
  final int type;
  UserHistoryPage({this.type = 0, super.key})
      : controller = Get.put(
          UserHistoryController(type),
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
