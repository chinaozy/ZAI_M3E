import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/app_constant.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/utils.dart';
import 'package:zai_m3e/models/user/user_center_model.dart';
import 'package:zai_m3e/modules/user/center/user_center_controller.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/page_list_view.dart';
import 'package:zai_m3e/widgets/user_photo.dart';
import 'package:get/get.dart';
import 'package:remixicon/remixicon.dart';

class UserCenterPage extends StatelessWidget {
  final int userId;
  final UserCenterController controller;
  UserCenterPage(this.userId, {super.key})
      : controller = Get.put(
          UserCenterController(userId),
          tag: "$userId",
        );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Obx(
          () => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              UserPhoto(
                url: controller.info.value?.photo ?? "",
                size: 32,
              ),
              AppStyle.hGap8,
              Flexible(
                child: Text(
                  controller.info.value?.nickname ?? "用户评论",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Obx(
              () => M3EButton.icon(
                style: controller.isFocus.value
                    ? M3EButtonStyle.tonal
                    : M3EButtonStyle.filled,
                size: M3EButtonSize.sm,
                onPressed: controller.focusLoadding.value
                    ? null
                    : controller.toggleFocus,
                icon: Icon(
                  controller.isFocus.value
                      ? Icons.check
                      : Icons.person_add_alt_1_outlined,
                ),
                label: Text(controller.isFocus.value ? "已关注" : "关注"),
              ),
            ),
          ),
        ],
      ),
      body: PageListView(
        pageController: controller,
        firstRefresh: true,
        showPageLoadding: true,
        separatorBuilder: (context, i) => Divider(
          endIndent: 16,
          indent: 16,
          color: Theme.of(context).colorScheme.outlineVariant,
          height: 1,
        ),
        itemBuilder: (context, i) => _buildItem(context, controller.list[i]),
      ),
    );
  }

  Widget _buildItem(BuildContext context, UserCenterCommentItem item) {
    return InkWell(
      onTap: () => _openDetail(item),
      child: Container(
        padding: AppStyle.edgeInsetsA12,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            NetImage(
              item.entity.cover,
              width: 80,
              height: 110,
              borderRadius: 4,
            ),
            AppStyle.hGap12,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    item.entity.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  AppStyle.vGap8,
                  Container(
                    width: double.infinity,
                    padding: AppStyle.edgeInsetsA12,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerLow,
                      borderRadius: AppStyle.radius12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SelectionArea(
                          child: Text(
                            item.content,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                        if (item.toCommentInfo != null &&
                            item.toCommentInfo!.content.isNotEmpty)
                          Container(
                            width: double.infinity,
                            margin: AppStyle.edgeInsetsT8,
                            padding: AppStyle.edgeInsetsA8,
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainer,
                              borderRadius: AppStyle.radius8,
                            ),
                            child: SelectionArea(
                              child: Text(
                                "${item.toCommentInfo!.authorNickname}: ${item.toCommentInfo!.content}",
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ),
                        AppStyle.vGap8,
                        Row(
                          children: [
                            Icon(
                              Remix.thumb_up_line,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              size: 14,
                            ),
                            AppStyle.hGap4,
                            Text(
                              "${item.likeAmount}",
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                            ),
                            AppStyle.hGap12,
                            Icon(
                              Remix.message_2_line,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              size: 14,
                            ),
                            AppStyle.hGap4,
                            Text(
                              "${item.replyAmount}",
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                            ),
                            const Spacer(),
                            Text(
                              Utils.formatTimestamp(item.createTime),
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openDetail(UserCenterCommentItem item) {
    if (item.entity.source == AppConstant.kTypeComic) {
      AppNavigator.toComicDetail(item.entity.id);
    } else if (item.entity.source == AppConstant.kTypeNovel) {
      AppNavigator.toNovelDetail(item.entity.id);
    }
  }
}
