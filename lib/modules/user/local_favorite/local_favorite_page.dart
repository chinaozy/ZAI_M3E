import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/models/db/local_favorite.dart';
import 'package:zai_m3e/modules/user/local_favorite/local_favorite_controller.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/page_grid_view.dart';
import 'package:zai_m3e/widgets/shadow_card.dart';

class LocalFavoritePage extends StatelessWidget {
  final LocalFavoriteController controller;
  LocalFavoritePage({super.key})
      : controller = Get.put(LocalFavoriteController());
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("本机收藏"),
      ),
      body: Stack(
        children: [
          LayoutBuilder(builder: (context, constraints) {
            var count = constraints.maxWidth ~/ 160;
            if (count < 3) count = 3;
            return PageGridView(
              pageController: controller,
              firstRefresh: true,
              crossAxisCount: count,
              padding: AppStyle.edgeInsetsA12.copyWith(bottom: 92),
              mainAxisSpacing: 12,
              crossAxisSpacing: 10,
              itemBuilder: (context, i) {
                var item = controller.list[i];
                return buildItem(context, item);
              },
            );
          }),
          Obx(
            () => Offstage(
              offstage: !controller.editMode.value,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: EdgeInsets.only(bottom: 16 + AppStyle.bottomBarHeight),
                  child: M3EHorizontalFloatingToolbar(
                    expanded: true,
                    content: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        M3EButton.icon(
                          style: M3EButtonStyle.filled,
                          size: M3EButtonSize.sm,
                          onPressed: controller.cancelFavorite,
                          icon: const Icon(Remix.heart_line, size: 18),
                          label: const Text("取消收藏"),
                        ),
                        AppStyle.hGap8,
                        M3EButton.icon(
                          style: M3EButtonStyle.tonal,
                          size: M3EButtonSize.sm,
                          onPressed: controller.cancelEdit,
                          icon: const Icon(Icons.close, size: 18),
                          label: const Text("取消"),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildItem(BuildContext context, LocalFavorite item) {
    final textTheme = Theme.of(context).textTheme;
    return ShadowCard(
      onTap: () {
        if (controller.editMode.value) {
          item.isChecked.value = !item.isChecked.value;
          return;
        }

        AppNavigator.toComicDetail(item.objId);
      },
      onLongPress: () {
        if (controller.editMode.value) {
          return;
        }

        item.isChecked.value = true;
        controller.editMode.value = true;
      },
      radius: 16,
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 27 / 36,
                child: NetImage(
                  item.cover,
                  borderRadius: 16,
                ),
              ),
              Padding(
                padding: AppStyle.edgeInsetsA8,
                child: Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
          Obx(
            () => Positioned(
              right: 2,
              top: 2,
              child: Offstage(
                offstage: !controller.editMode.value,
                child: Checkbox(
                  value: item.isChecked.value,
                  onChanged: (e) {
                    item.isChecked.value = e!;
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
