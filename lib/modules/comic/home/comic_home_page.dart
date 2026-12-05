import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/modules/comic/home/category/comic_category_view.dart';
import 'package:zai_m3e/modules/comic/home/comic_home_controller.dart';
import 'package:zai_m3e/modules/comic/home/latest/comic_latest_view.dart';
import 'package:zai_m3e/modules/comic/home/rank/comic_rank_view.dart';
import 'package:zai_m3e/modules/comic/home/recommend/comic_recommend_view.dart';
import 'package:zai_m3e/modules/comic/home/special/comic_special_view.dart';
import 'package:zai_m3e/widgets/tab_appbar.dart';

class ComicHomePage extends GetView<ComicHomeController> {
  const ComicHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TabAppBar(
        tabs: const [
          Tab(text: "推荐"),
          Tab(text: "更新"),
          Tab(text: "分类"),
          Tab(text: "排行"),
          Tab(text: "专题"),
        ],
        controller: controller.tabController,
        action: IconButton.filledTonal(
          onPressed: controller.search,
          tooltip: "搜索漫画",
          icon: const Icon(Remix.search_line, size: 20),
        ),
      ),
      body: TabBarView(
        controller: controller.tabController,
        children: [
          ComicRecommendView(),
          ComicLatestView(),
          ComicCategoryView(),
          ComicRankView(),
          ComicSpecialView(),
        ],
      ),
    );
  }
}
