import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/modules/comic/home/category/comic_category_controller.dart';
import 'package:zai_m3e/widgets/keep_alive_wrapper.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/page_grid_view.dart';
import 'package:zai_m3e/widgets/shadow_card.dart';

class ComicCategoryView extends StatelessWidget {
  final ComicCategoryController controller;
  ComicCategoryView({super.key})
      : controller = Get.put(ComicCategoryController());

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    return LayoutBuilder(builder: (context, constraints) {
      var count = constraints.maxWidth ~/ 160;
      if (count < 3) count = 3;
      return KeepAliveWrapper(
        child: PageGridView(
          pageController: controller,
          firstRefresh: true,
          loadMore: false,
          crossAxisCount: count,
          padding: AppStyle.edgeInsetsH12.copyWith(top: 6, bottom: 16),
          mainAxisSpacing: 12,
          crossAxisSpacing: 10,
          itemBuilder: (context, i) {
            var item = controller.list[i];
            return ShadowCard(
              radius: 16,
              onTap: () {
                controller.toDetail(item);
              },
              child: Column(
                children: [
                  AspectRatio(
                    aspectRatio: 1.0,
                    child: NetImage(
                      item.cover,
                      borderRadius: 16,
                    ),
                  ),
                  Padding(
                    padding: AppStyle.edgeInsetsA8,
                    child: Text(
                      item.title,
                      textAlign: TextAlign.center,
                      style: textTheme.labelLarge?.copyWith(
                        height: 1.1,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
    });
  }
}
