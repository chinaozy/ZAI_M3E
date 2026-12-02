import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/modules/user/comment/user_comment_view.dart';
import 'package:zai_m3e/widgets/m3e_pill_tab_bar.dart';

class UserCommentPage extends StatelessWidget {
  final int userId;
  const UserCommentPage(this.userId, {super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const M3EPillTabBar(
            labelPadding: AppStyle.edgeInsetsH20,
            tabs: [
              Tab(text: "漫画"),
              Tab(text: "小说"),
              Tab(text: "新闻"),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            UserCommentView(type: 0, userId: userId),
            UserCommentView(type: 1, userId: userId),
            UserCommentView(type: 2, userId: userId),
          ],
        ),
      ),
    );
  }
}
