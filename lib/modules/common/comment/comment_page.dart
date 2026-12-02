import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/modules/common/comment/comment_list_view.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/widgets/m3e_pill_tab_bar.dart';

class CommentPage extends StatelessWidget {
  final int objId;
  final int type;
  const CommentPage({required this.objId, required this.type, super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const M3EPillTabBar(
            tabs: [
              Tab(text: "最新评论"),
              Tab(text: "热门评论"),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            CommentListView(objId: objId, type: type, isHot: false),
            CommentListView(objId: objId, type: type, isHot: true),
          ],
        ),
        floatingActionButton: M3EFab(
          tooltip: "发布评论",
          onPressed: () {
            AppNavigator.toAddComment(objId: objId, type: type);
          },
          icon: const Icon(Icons.add),
        ),
      ),
    );
  }
}
