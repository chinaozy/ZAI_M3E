import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/modules/user/login/user_login_controller.dart';

class UserLoginDialog extends StatelessWidget {
  final UserLoginController controller = Get.put(UserLoginController());
  UserLoginDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: AppStyle.radius28,
      ),
      child: Container(
        constraints: const BoxConstraints(
          maxWidth: 400,
        ),
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      "登录",
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: Get.back,
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            AppStyle.vGap12,
            Padding(
              padding: AppStyle.edgeInsetsH24,
              child: TextField(
                controller: controller.userNameController,
                autofocus: true,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  hintText: "请输入用户名/手机号",
                  labelText: "用户名/手机号",
                  contentPadding: AppStyle.edgeInsetsH16,
                ),
              ),
            ),
            AppStyle.vGap12,
            Padding(
              padding: AppStyle.edgeInsetsH24,
              child: TextField(
                controller: controller.passwordController,
                obscureText: true,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  hintText: "请输入密码",
                  labelText: "密码",
                  contentPadding: AppStyle.edgeInsetsH16,
                ),
                onSubmitted: (e) {
                  controller.login();
                },
              ),
            ),
            AppStyle.vGap24,
            Padding(
              padding: AppStyle.edgeInsetsH24,
              child: SizedBox(
                width: double.infinity,
                child: Obx(
                  () => M3EButton(
                    style: M3EButtonStyle.filled,
                    size: M3EButtonSize.md,
                    enabled: !controller.loadding.value,
                    onPressed:
                        controller.loadding.value ? null : controller.login,
                    child: controller.loadding.value
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Text("登录"),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
