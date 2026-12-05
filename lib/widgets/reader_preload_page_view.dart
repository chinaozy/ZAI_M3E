import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// 支持多页预加载且基于 Flutter 原生 [PageController] 的横向分页视图
///
/// 相比 `preload_page_view` 0.2.0 私有 `_PagePosition` 在布局刷新时会将负向越界位移
/// (`pixels < 0`) 强制重置为 `0.0` 的缺陷，此组件复用原生 [PageController]，
/// 确保第一页向右（或反向模式下向左）拉动时可以顺畅触发 `EasyRefresh` 切换上一话。
class ReaderPreloadPageView extends StatefulWidget {
  final PageController controller;
  final bool reverse;
  final ScrollPhysics? physics;
  final int itemCount;
  final int preloadPagesCount;
  final ValueChanged<int>? onPageChanged;
  final IndexedWidgetBuilder itemBuilder;

  const ReaderPreloadPageView({
    super.key,
    required this.controller,
    this.reverse = false,
    this.physics,
    required this.itemCount,
    this.preloadPagesCount = 1,
    this.onPageChanged,
    required this.itemBuilder,
  });

  @override
  State<ReaderPreloadPageView> createState() => _ReaderPreloadPageViewState();
}

class _ReaderPreloadPageViewState extends State<ReaderPreloadPageView> {
  late int _lastReportedPage;
  late final SliverChildBuilderDelegate _childrenDelegate =
      SliverChildBuilderDelegate(widget.itemBuilder, childCount: widget.itemCount);
  SliverChildBuilderDelegate? _activeDelegate;

  @override
  void initState() {
    super.initState();
    _lastReportedPage = widget.controller.initialPage;
    _activeDelegate = _childrenDelegate;
  }

  @override
  void didUpdateWidget(covariant ReaderPreloadPageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.itemBuilder != oldWidget.itemBuilder ||
        widget.itemCount != oldWidget.itemCount) {
      _activeDelegate = SliverChildBuilderDelegate(
        widget.itemBuilder,
        childCount: widget.itemCount,
      );
    }
  }

  AxisDirection _getDirection(BuildContext context) {
    final TextDirection textDirection = Directionality.of(context);
    final AxisDirection axisDirection =
        textDirectionToAxisDirection(textDirection);
    return widget.reverse ? flipAxisDirection(axisDirection) : axisDirection;
  }

  @override
  Widget build(BuildContext context) {
    final axisDirection = _getDirection(context);
    final physics = const PageScrollPhysics().applyTo(widget.physics);
    final cacheExtent = widget.preloadPagesCount < 1
        ? 0.0
        : (widget.preloadPagesCount == 1
            ? 1.0
            : MediaQuery.sizeOf(context).width * widget.preloadPagesCount - 1);

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.depth == 0 &&
            widget.onPageChanged != null &&
            notification is ScrollUpdateNotification) {
          final metrics = notification.metrics as PageMetrics;
          final currentPage = metrics.page?.round();
          if (currentPage != null && currentPage != _lastReportedPage) {
            _lastReportedPage = currentPage;
            widget.onPageChanged!(currentPage);
          }
        }
        return false;
      },
      child: Scrollable(
        axisDirection: axisDirection,
        controller: widget.controller,
        physics: physics,
        viewportBuilder: (BuildContext context, ViewportOffset position) {
          return Viewport(
            scrollCacheExtent: ScrollCacheExtent.pixels(cacheExtent),
            axisDirection: axisDirection,
            offset: position,
            slivers: <Widget>[
              SliverFillViewport(
                viewportFraction: widget.controller.viewportFraction,
                delegate: _activeDelegate!,
              ),
            ],
          );
        },
      ),
    );
  }
}
