import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/utils.dart';
import 'package:zai_m3e/models/comment/user_comment_item.dart';
import 'package:zai_m3e/modules/user/comment/user_comment_controller.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/widgets/keep_alive_wrapper.dart';
import 'package:zai_m3e/widgets/net_image.dart';
import 'package:zai_m3e/widgets/page_list_view.dart';
import 'package:zai_m3e/widgets/shadow_card.dart';
import 'package:get/get.dart';
import 'package:remixicon/remixicon.dart';

class UserCommentView extends StatelessWidget {
  final int type;
  final int userId;
  final UserCommentController controller;
  UserCommentView({
    required this.type,
    required this.userId,
    super.key,
  }) : controller = Get.put(
          UserCommentController(
            type: type,
            userId: userId,
          ),
          tag: "${userId}_$type",
        );

  @override
  Widget build(BuildContext context) {
    return KeepAliveWrapper(
      child: PageListView(
        pageController: controller,
        padding: AppStyle.edgeInsetsH12.copyWith(top: 8, bottom: 16),
        firstRefresh: true,
        separatorBuilder: (context, i) => AppStyle.vGap8,
        itemBuilder: (context, i) {
          var item = controller.list[i];
          final cs = Theme.of(context).colorScheme;
          final tt = Theme.of(context).textTheme;
          //TODO 跳转评论详情
          return ShadowCard(
            onTap: () => toDetail(item),
            child: Padding(
              padding: AppStyle.edgeInsetsA12,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NetImage(
                    item.objCover,
                    width: 60,
                    borderRadius: 10,
                  ),
                  AppStyle.hGap12,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Text(
                          item.objName,
                          style: tt.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        AppStyle.vGap8,
                        Container(
                          padding: AppStyle.edgeInsetsA12,
                          decoration: BoxDecoration(
                            color: cs.surfaceContainer,
                            borderRadius: AppStyle.radius12,
                          ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            SelectionArea(
                              child: Text(item.content, style: tt.bodyMedium),
                            ),
                            Visibility(
                              visible: item.mastercomment != null,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: cs.surfaceContainer,
                                  borderRadius: AppStyle.radius8,
                                ),
                                padding: AppStyle.edgeInsetsA8,
                                margin: AppStyle.edgeInsetsV4,
                                child: SelectionArea(
                                  child: Text(
                                    "${item.mastercomment?.nickname}：${item.mastercomment?.content}",
                                    style: tt.bodySmall,
                                  ),
                                ),
                              ),
                            ),
                            AppStyle.vGap4,
                            Row(
                              children: [
                                Icon(
                                  Remix.thumb_up_line,
                                  color: cs.onSurfaceVariant,
                                  size: 14,
                                ),
                                AppStyle.hGap4,
                                Text(
                                  "${item.likeAmount}",
                                  style: tt.labelSmall?.copyWith(
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                                AppStyle.hGap12,
                                Icon(
                                  Remix.message_2_line,
                                  color: cs.onSurfaceVariant,
                                  size: 14,
                                ),
                                AppStyle.hGap4,
                                Text(
                                  "${item.likeAmount}",
                                  style: tt.labelSmall?.copyWith(
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                                const Expanded(child: SizedBox()),
                                Text(
                                  Utils.formatTimestamp(item.createTime),
                                  style: tt.labelSmall?.copyWith(
                                    color: cs.onSurfaceVariant,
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
        },
      ),
    );
  }

  void toDetail(UserCommentItem item) {
    //漫画
    if (type == 0) {
      AppNavigator.toComicDetail(item.objId);
    } else if (type == 1) {
      AppNavigator.toNovelDetail(item.objId);
    } else if (type == 2) {
      AppNavigator.toNewsDetail(url: item.pageUrl ?? "");
    }
  }
}
