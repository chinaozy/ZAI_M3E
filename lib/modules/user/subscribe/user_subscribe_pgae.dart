import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/modules/user/subscribe/comic/comic_subscribe_view.dart';
import 'package:zai_m3e/modules/user/subscribe/novel/novel_subscribe_view.dart';
import 'package:zai_m3e/modules/user/subscribe/user_subscribe_controller.dart';
import 'package:zai_m3e/services/user_service.dart';
import 'package:zai_m3e/widgets/tab_appbar.dart';

class UserSubscribePage extends StatelessWidget {
  final UserSubscribeController controller;
  final int type;
  final bool isRootTab;
  final String? controllerTag;

  UserSubscribePage({
    this.type = 0,
    this.isRootTab = false,
    this.controllerTag,
    super.key,
  }) : controller = Get.put(
          UserSubscribeController(type, isRootTab: isRootTab),
          tag: controllerTag ?? DateTime.now().millisecondsSinceEpoch.toString(),
        );

  @override
  Widget build(BuildContext context) {
    const tabs = [
      Tab(text: "漫画"),
      Tab(text: "小说"),
      // Tab(text: "新闻"),
    ];

    return Scaffold(
      appBar: TabAppBar(
        tabs: tabs,
        controller: controller.tabController,
        leading: isRootTab ? null : const BackButton(),
      ),
      body: Obx(
        () => UserService.instance.logined.value
            ? TabBarView(
                controller: controller.tabController,
                children: [
                  ComicSubscribeView(),
                  NovelSubscribeView(),
                  // NewsSubscribeView(),
                ],
              )
            : _buildLoginPrompt(context),
      ),
    );
  }

  Widget _buildLoginPrompt(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            M3EContainer(
              Shapes.heart,
              width: 88,
              height: 88,
              color: cs.primaryContainer,
              child: Icon(
                Remix.heart_3_line,
                size: 36,
                color: cs.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              "登录后查看我的订阅",
              style: tt.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
            ),
            AppStyle.vGap8,
            Text(
              "登录账号即可同步追更列表与阅读进度",
              textAlign: TextAlign.center,
              style: tt.bodyMedium?.copyWith(
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            M3EButton(
              style: M3EButtonStyle.filled,
              size: M3EButtonSize.md,
              onPressed: UserService.instance.login,
              child: const Text("立即登录"),
            ),
          ],
        ),
      ),
    );
  }
}
