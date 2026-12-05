import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/app_style.dart';
import 'package:zai_m3e/app/dialog_utils.dart';
import 'package:zai_m3e/app/utils.dart';
import 'package:zai_m3e/modules/index/index_controller.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/services/app_settings_service.dart';
import 'package:zai_m3e/services/user_service.dart';

class UserHomeController extends GetxController {
  final AppSettingsService settings = AppSettingsService.instance;

  @override
  void onInit() {
    UserService.instance.refreshProfile();
    super.onInit();
  }

  /// 登录
  void login() {
    UserService.instance.login();
  }

  /// 退出登录
  void logout() async {
    var result = await DialogUtils.showAlertDialog(
      "确定要退出登录吗？",
      title: "退出登录",
    );
    if (result) {
      UserService.instance.logout();
    }
  }

  /// 主题设置
  void setTheme([BuildContext? context]) {
    settings.changeTheme(context);
  }

  /// 关于我们
  void about() {
    DialogUtils.showAppDialog(AboutDialog(
      applicationIcon: Container(
        decoration: BoxDecoration(
          border: Border.all(
            color: Colors.grey.withValues(alpha: .2),
          ),
          borderRadius: AppStyle.radius12,
        ),
        child: ClipRRect(
          borderRadius: AppStyle.radius12,
          child: Image.asset(
            'assets/images/logo.png',
            width: 48,
            height: 48,
          ),
        ),
      ),
      applicationName: "ZAI-X",
      applicationVersion:
          "Ver ${Utils.packageInfo.version} (${Utils.packageInfo.buildNumber})",
      applicationLegalese: "@xiaoyaocz",
    ));
  }

  /// 检查更新
  void checkUpdate() {
    Utils.checkUpdate(showMsg: true);
  }

  /// 订阅
  void toUserSubscribe() async {
    if (!await UserService.instance.login()) {
      return;
    }
    if (Get.isRegistered<IndexController>()) {
      Get.find<IndexController>().openSubscribeTab(type: 0);
    } else {
      AppNavigator.toUserSubscribe(type: 0);
    }
  }

  /// 历史
  void toUserHistory() async {
    if (!await UserService.instance.login()) {
      return;
    }
    AppNavigator.toUserHistory();
  }

  /// 本机历史
  void toLocalHistory() async {
    if (!await UserService.instance.login()) {
      return;
    }
    AppNavigator.toUserHistory();
  }

  void toSettings() async {
    AppNavigator.toSettings();
  }

  void comicDownload() {
    AppNavigator.toComicDownloadManage(0);
  }

  void novelDownload() {
    AppNavigator.toNovelDownloadManage(0);
  }

  void userComment() {
    AppNavigator.toUserComment(int.tryParse(UserService.instance.userId) ?? 0);
  }

  void toFavorite() {
    AppNavigator.tolocalFavorite();
  }
}
