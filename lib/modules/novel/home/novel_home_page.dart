import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/modules/novel/home/category/novel_category_view.dart';
import 'package:zai_m3e/modules/novel/home/latest/novel_latest_view.dart';
import 'package:zai_m3e/modules/novel/home/novel_home_controller.dart';
import 'package:zai_m3e/modules/novel/home/rank/novel_rank_view.dart';
import 'package:zai_m3e/modules/novel/home/recommend/novel_recommend_view.dart';
import 'package:zai_m3e/widgets/tab_appbar.dart';

class NovelHomePage extends GetView<NovelHomeController> {
  const NovelHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TabAppBar(
        tabs: const [
          Tab(text: "推荐"),
          Tab(text: "更新"),
          Tab(text: "分类"),
          Tab(text: "排行"),
        ],
        controller: controller.tabController,
        action: IconButton.filledTonal(
          onPressed: controller.search,
          tooltip: "搜索轻小说",
          icon: const Icon(Remix.search_line, size: 20),
        ),
      ),
      body: TabBarView(
        controller: controller.tabController,
        children: [
          NovelRecommendView(),
          NovelLatestView(),
          NovelCategoryView(),
          NovelRankView(),
        ],
      ),
    );
  }
}
