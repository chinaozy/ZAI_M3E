import 'package:easy_refresh/easy_refresh.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/controller/base_controller.dart';
import 'package:zai_m3e/widgets/custom_header.dart';
import 'package:zai_m3e/widgets/status/app_empty_widget.dart';
import 'package:zai_m3e/widgets/status/app_error_widget.dart';
import 'package:zai_m3e/widgets/status/app_loadding_widget.dart';

typedef IndexedWidgetBuilder = Widget Function(BuildContext context, int index);

class PageListView extends StatelessWidget {
  final BasePageController pageController;
  final IndexedWidgetBuilder itemBuilder;
  final IndexedWidgetBuilder? separatorBuilder;
  final EdgeInsets? padding;
  final bool firstRefresh;
  final Function()? onLoginSuccess;
  final bool showPageLoadding;
  final bool loadMore;
  final Widget? header;
  final Widget? emptyExtraAction;
  const PageListView({
    required this.itemBuilder,
    required this.pageController,
    this.padding,
    this.firstRefresh = false,
    this.showPageLoadding = false,
    this.separatorBuilder,
    this.onLoginSuccess,
    this.loadMore = true,
    this.header,
    this.emptyExtraAction,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final listLength = pageController.list.length;
      final isLoading = pageController.pageLoadding.value;
      return Stack(
        children: [
          EasyRefresh.builder(
            header: const M3ERefreshHeader(),
            footer: loadMore ? const M3ERefreshFooter() : null,
            controller: pageController.easyRefreshController,
            refreshOnStart: firstRefresh && listLength == 0,
            onLoad: loadMore ? pageController.loadData : null,
            onRefresh: pageController.refreshData,
            childBuilder: (context, physics) => ListView.separated(
              physics: physics,
              padding: padding ?? EdgeInsets.zero,
              controller: pageController.scrollController,
              itemCount: header == null ? listLength : listLength + 1,
              itemBuilder: header == null
                  ? itemBuilder
                  : (context, index) {
                      if (index == 0) {
                        return header;
                      }
                      return itemBuilder.call(context, index - 1);
                    },
              separatorBuilder: header == null
                  ? (separatorBuilder ?? (context, i) => const SizedBox())
                  : (context, index) {
                      if (index == 0) {
                        return const SizedBox();
                      }
                      return separatorBuilder?.call(context, index - 1) ??
                          const SizedBox();
                    },
            ),
          ),
          Offstage(
            offstage: !pageController.pageEmpty.value,
            child: AppEmptyWidget(
              onRefresh: () => pageController.refreshData(),
              extraAction: emptyExtraAction,
            ),
          ),
          Offstage(
            offstage: !(isLoading && listLength == 0 &&
                (showPageLoadding || pageController.currentPage == 1)),
            child: const AppLoaddingWidget(),
          ),
          Offstage(
            offstage: !pageController.pageError.value,
            child: AppErrorWidget(
              errorMsg: pageController.errorMsg.value,
              error: pageController.error,
              onRefresh: () => pageController.refreshData(),
            ),
          ),
        ],
      );
    });
  }
}
