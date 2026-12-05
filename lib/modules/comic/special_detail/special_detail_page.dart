import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_constant.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/models/comic/special_detail_model.dart';
import 'package:zai_m3e/modules/comic/special_detail/special_detail_controller.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/services/user_service.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/shadow_card.dart';
import 'package:zai_m3e/widgets/status/app_error_widget.dart';
import 'package:zai_m3e/widgets/status/app_loadding_widget.dart';

class SpecialDetailPage extends StatelessWidget {
  final int id;
  final SpecialDetailController controller;
  SpecialDetailPage(this.id, {super.key})
      : controller = Get.put(
          SpecialDetailController(id),
          tag: "$id",
        );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Obx(
          () => Text(controller.detail.value?.title ?? "专题"),
        ),
      ),
      body: Obx(
        () => Stack(
          children: [
            Offstage(
              offstage: controller.detail.value == null,
              child: ListView.separated(
                padding: EdgeInsets.fromLTRB(
                    12, 8, 12, 92 + AppStyle.bottomBarHeight),
                itemCount: (controller.detail.value?.comics.length ?? 0) + 1,
                separatorBuilder: (context, i) => AppStyle.vGap8,
                itemBuilder: (context, i) {
                  if (i == 0) {
                    return buildHeader(context);
                  }
                  var item = controller.detail.value!.comics[i - 1];
                  return buildItem(context, item);
                },
              ),
            ),
            Obx(
              () => Offstage(
                offstage: !controller.pageLoadding.value,
                child: const AppLoaddingWidget(),
              ),
            ),
            Obx(
              () => Offstage(
                offstage: !controller.pageError.value,
                child: AppErrorWidget(
                  errorMsg: controller.errorMsg.value,
                  onRefresh: () => controller.loadData(),
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16 + AppStyle.bottomBarHeight,
              child: Center(
                child: M3EHorizontalFloatingToolbar(
                  expanded: true,
                  content: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      M3EButton.icon(
                        style: M3EButtonStyle.text,
                        size: M3EButtonSize.sm,
                        onPressed: controller.subscribeAll,
                        icon: const Icon(Remix.heart_line, size: 18),
                        label: const Text("订阅全部"),
                      ),
                      Obx(
                        () => M3EButton.icon(
                          style: M3EButtonStyle.text,
                          size: M3EButtonSize.sm,
                          onPressed: controller.comment,
                          icon: const Icon(Remix.chat_2_line, size: 18),
                          label: Text(
                              "评论(${controller.detail.value?.commentAmount ?? 0})"),
                        ),
                      ),
                      M3EButton.icon(
                        style: M3EButtonStyle.text,
                        size: M3EButtonSize.sm,
                        onPressed: controller.share,
                        icon: const Icon(Remix.share_box_line, size: 18),
                        label: const Text("分享"),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildItem(BuildContext context, ComicSpecialComicModel item) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return ShadowCard(
      onTap: () {
        AppNavigator.toComicDetail(item.id);
      },
      child: Padding(
        padding: AppStyle.edgeInsetsA12,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            NetImage(
              item.cover,
              width: 80,
              height: 110,
              borderRadius: 12,
            ),
            AppStyle.hGap12,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  AppStyle.vGap4,
                  Text(
                    item.recommendBrief,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.primary,
                    ),
                  ),
                  AppStyle.vGap4,
                  Text(
                    item.recommendReason,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Obx(() {
              final subscribed =
                  UserService.instance.subscribedComicIds.contains(item.id);
              return subscribed
                  ? IconButton.filledTonal(
                      icon: Icon(Remix.heart_fill, color: colorScheme.primary),
                      onPressed: () {
                        UserService.instance.cancelSubscribe(
                          [item.id],
                          AppConstant.kTypeComic,
                        );
                      },
                    )
                  : IconButton(
                      icon: Icon(
                        Remix.heart_line,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      onPressed: () {
                        UserService.instance.addSubscribe(
                          [item.id],
                          AppConstant.kTypeComic,
                        );
                      },
                    );
            }),
          ],
        ),
      ),
    );
  }

  Widget buildHeader(BuildContext context) {
    if (controller.detail.value == null) {
      return const SizedBox();
    }
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    var detail = controller.detail.value!;
    final hasCover = detail.mobileHeaderPic.trim().isNotEmpty;
    final hasDescription = detail.description.trim().isNotEmpty;
    return ShadowCard(
      radius: 20,
      color: colorScheme.surfaceContainerLow,
      child: Padding(
        padding: AppStyle.edgeInsetsA12,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasCover)
              Container(
                constraints: const BoxConstraints(
                  maxWidth: 500,
                ),
                child: AspectRatio(
                  aspectRatio: 710 / 354,
                  child: NetImage(
                    detail.mobileHeaderPic,
                    borderRadius: 14,
                    width: 710,
                    height: 354,
                  ),
                ),
              ),
            if (hasCover && hasDescription) AppStyle.vGap12,
            if (hasDescription)
              SelectionArea(
                child: Text(
                  detail.description,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
