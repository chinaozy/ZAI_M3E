import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/models/comment/comment_item.dart';
import 'package:zai_m3e/modules/common/comment/add_comment_controller.dart';

class AddCommentPage extends StatelessWidget {
  final int type;
  final int objId;
  final CommentItem? replyItem;
  final AddCommentController controller;
  AddCommentPage({
    super.key,
    required this.objId,
    required this.type,
    this.replyItem,
  }) : controller = Get.put(
          AddCommentController(objId: objId, type: type, replyItem: replyItem),
          tag: DateTime.now().millisecondsSinceEpoch.toString(),
        );

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text("添加评论"),
      ),
      body: ListView(
        padding: AppStyle.edgeInsetsA12,
        children: [
          Visibility(
            visible: replyItem != null,
            child: Container(
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHigh,
                borderRadius: AppStyle.radius16,
              ),
              margin: AppStyle.edgeInsetsB12,
              padding: AppStyle.edgeInsetsA12,
              child: Text(
                "${replyItem?.nickname}：${replyItem?.content}",
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          TextField(
            controller: controller.textEditingController,
            decoration: InputDecoration(
              hintText: "你想说点什么...",
              contentPadding: AppStyle.edgeInsetsA12,
              border: OutlineInputBorder(
                borderRadius: AppStyle.radius20,
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppStyle.radius20,
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: AppStyle.radius20,
                borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
              ),
            ),
            onSubmitted: (e) {
              controller.submit();
            },
            minLines: 4,
            maxLines: 6,
            maxLength: 1000,
          ),
          AppStyle.vGap12,
          M3EButton(
            style: M3EButtonStyle.filled,
            size: M3EButtonSize.md,
            onPressed: controller.submit,
            child: const Text("发布"),
          ),
        ],
      ),
    );
  }
}
