import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/app/controller/base_controller.dart';
import 'package:zai_m3e/widgets/custom_header.dart';
import 'package:zai_m3e/widgets/status/app_empty_widget.dart';
import 'package:zai_m3e/widgets/status/app_error_widget.dart';
import 'package:zai_m3e/widgets/status/app_loadding_widget.dart';

class PageGridView extends StatelessWidget {
  final BasePageController pageController;
  final IndexedWidgetBuilder itemBuilder;
  final EdgeInsets? padding;
  final bool firstRefresh;
  final Function()? onLoginSuccess;
  final bool showPageLoadding;
  final double crossAxisSpacing, mainAxisSpacing;
  final int crossAxisCount;
  final bool loadMore;
  const PageGridView({
    required this.itemBuilder,
    required this.pageController,
    this.padding,
    this.firstRefresh = false,
    this.showPageLoadding = false,
    this.onLoginSuccess,
    this.crossAxisSpacing = 0.0,
    this.mainAxisSpacing = 0.0,
    required this.crossAxisCount,
    this.loadMore = true,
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
            childBuilder: (context, physics) => MasonryGridView.count(
              physics: physics,
              padding: padding ?? EdgeInsets.zero,
              controller: pageController.scrollController,
              itemCount: listLength,
              itemBuilder: itemBuilder,
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: crossAxisSpacing,
              mainAxisSpacing: mainAxisSpacing,
            ),
          ),
          Offstage(
            offstage: !pageController.pageEmpty.value,
            child: AppEmptyWidget(
              onRefresh: () => pageController.refreshData(),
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
