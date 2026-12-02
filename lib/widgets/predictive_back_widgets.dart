import 'dart:ui' show clampDouble, lerpDouble;

import 'package:flutter/material.dart' as legacy
    show PageTransitionsBuilder;
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/routes/app_navigator.dart';
import 'package:zai_m3e/services/app_settings_service.dart';

/// M3E 预测性返回页面转场（`material_ui`）：
/// - 预测性返回手势触发时，若当前是嵌套子路由且顶层 Root Navigator 有遮罩页/阅读器/弹窗或侧抽屉打开，
///   则抑制子路由手势响应，彻底避免一次返回连带退出两层页面；
/// - 手动点击返回或正常编程跳转时，采用平滑叠层淡入+右滑退场，保持底层页面全程可见，避免淡出至全白空白。
class M3EPredictiveBackPageTransitionsBuilder extends PageTransitionsBuilder {
  const M3EPredictiveBackPageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 260);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 220);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return _GuardedPredictiveBackPageTransition(
      route: route,
      animation: animation,
      child: child,
    );
  }
}

/// Legacy `flutter/material.dart` 镜像预测性返回转场，供 `GetMaterialApp` 根路由使用
class LegacyM3EPredictiveBackPageTransitionsBuilder
    extends legacy.PageTransitionsBuilder {
  const LegacyM3EPredictiveBackPageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 260);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 220);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return _GuardedPredictiveBackPageTransition(
      route: route,
      animation: animation,
      child: child,
    );
  }
}

bool get _isEInkMode =>
    Get.isRegistered<AppSettingsService>() &&
    AppSettingsService.instance.eInkMode.value;

/// GetX 全局自定义转场：绕过 `Transition.native` 硬编码默认主题的问题，
/// 统一接入 [M3EPredictiveBackPageTransitionsBuilder]（电子墨水模式下自动关闭动画）。
class M3EGetCustomTransition extends CustomTransition {
  @override
  Widget buildTransition(
    BuildContext context,
    Curve? curve,
    Alignment? alignment,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (_isEInkMode) {
      return child;
    }
    final route = ModalRoute.of(context);
    if (route is PageRoute) {
      return const M3EPredictiveBackPageTransitionsBuilder().buildTransitions(
        route,
        context,
        animation,
        secondaryAnimation,
        child,
      );
    }
    return child;
  }
}

/// 绑定 [M3EPredictiveBackPageTransitionsBuilder] 的 GetX 路由，确保子路由也能响应并受根路由锁保护
class M3EGetPageRoute<T> extends GetPageRoute<T> {
  M3EGetPageRoute({
    super.settings,
    super.page,
    super.binding,
    super.bindings,
    super.routeName,
    super.parameter,
    super.middlewares,
    super.fullscreenDialog,
    super.maintainState,
    super.opaque,
    super.popGesture,
    super.transitionDuration = const Duration(milliseconds: 260),
  });

  @override
  Duration get transitionDuration =>
      _isEInkMode ? Duration.zero : const Duration(milliseconds: 260);

  @override
  Duration get reverseTransitionDuration =>
      _isEInkMode ? Duration.zero : const Duration(milliseconds: 220);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (_isEInkMode) {
      return child;
    }
    return const M3EPredictiveBackPageTransitionsBuilder().buildTransitions(
      this,
      context,
      animation,
      secondaryAnimation,
      child,
    );
  }
}

class _GuardedPredictiveBackPageTransition extends StatefulWidget {
  final PageRoute<dynamic> route;
  final Animation<double> animation;
  final Widget child;

  const _GuardedPredictiveBackPageTransition({
    required this.route,
    required this.animation,
    required this.child,
  });

  @override
  State<_GuardedPredictiveBackPageTransition> createState() =>
      _GuardedPredictiveBackPageTransitionState();
}

class _GuardedPredictiveBackPageTransitionState
    extends State<_GuardedPredictiveBackPageTransition>
    with WidgetsBindingObserver {
  bool _isGestureOwner = false;
  PredictiveBackEvent? _startEvent;
  PredictiveBackEvent? _currentEvent;
  bool _isCommitted = false;
  double _commitScale = 1.0;
  double _commitDx = 0.0;
  double _commitDy = 0.0;
  double _commitRadius = 0.0;
  bool _commitRightEdge = false;

  static final Animatable<Offset> _slideTween = Tween<Offset>(
    begin: const Offset(0.14, 0.0),
    end: Offset.zero,
  ).chain(CurveTween(curve: Curves.easeOutCubic));

  static final Animatable<double> _fadeTween = Tween<double>(
    begin: 0.0,
    end: 1.0,
  ).chain(CurveTween(curve: Curves.easeOutCubic));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  bool get _isSubNavigatorRoute {
    final subState = AppNavigator.subNavigatorKey?.currentState;
    return subState != null && widget.route.navigator == subState;
  }

  bool get _canHandlePredictiveBack {
    if (!mounted) return false;
    if (!widget.route.isCurrent || !widget.route.popGestureEnabled) {
      return false;
    }
    if (AppNavigator.hasOpenDrawer) return false;
    final hasRootOverlay = AppNavigator.hasRootOverlay ||
        (Get.context != null && Navigator.canPop(Get.context!));
    if (_isSubNavigatorRoute && hasRootOverlay) {
      return false;
    }
    return true;
  }

  ({double scale, double dx, double dy, double radius, bool isRightEdge})
      _computePreviewMetrics(Size size, double progress) {
    final p = progress.clamp(0.0, 1.0);
    final scale = 1.0 - 0.10 * p;
    final xMax = (size.width / 20.0) - 8.0;
    final yMax = (size.height / 20.0) - 8.0;
    final isRightEdge = _currentEvent?.swipeEdge == SwipeEdge.right;
    final dx = (isRightEdge ? -xMax : xMax) * p;
    final rawDy = (_currentEvent?.touchOffset?.dy ?? 0) -
        (_startEvent?.touchOffset?.dy ?? 0);
    final dy = clampDouble(rawDy / size.height, -1.0, 1.0) * yMax;
    final radius = 32.0 * p;
    return (
      scale: scale,
      dx: dx,
      dy: dy,
      radius: radius,
      isRightEdge: isRightEdge,
    );
  }

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) {
    if (backEvent.isButtonEvent || !_canHandlePredictiveBack) {
      return false;
    }
    _isGestureOwner = true;
    _isCommitted = false;
    widget.route.handleStartBackGesture(progress: 1.0 - backEvent.progress);
    setState(() {
      _startEvent = backEvent;
      _currentEvent = backEvent;
    });
    return true;
  }

  @override
  void handleUpdateBackGestureProgress(PredictiveBackEvent backEvent) {
    if (!_isGestureOwner || !mounted) return;
    widget.route.handleUpdateBackGestureProgress(
      progress: 1.0 - backEvent.progress,
    );
    setState(() {
      _currentEvent = backEvent;
    });
  }

  @override
  void handleCancelBackGesture() {
    if (!_isGestureOwner || !mounted) return;
    _isGestureOwner = false;
    _isCommitted = false;
    widget.route.handleCancelBackGesture();
  }

  @override
  void handleCommitBackGesture() {
    if (!_isGestureOwner || !mounted) return;
    _isGestureOwner = false;
    final size = MediaQuery.sizeOf(context);
    final snapshot = _computePreviewMetrics(
      size,
      1.0 - widget.animation.value,
    );
    setState(() {
      _commitScale = snapshot.scale;
      _commitDx = snapshot.dx;
      _commitDy = snapshot.dy;
      _commitRadius = snapshot.radius;
      _commitRightEdge = snapshot.isRightEdge;
      _isCommitted = true;
    });
    widget.route.handleCommitBackGesture();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return AnimatedBuilder(
      animation: widget.animation,
      builder: (context, child) {
        if (_isCommitted) {
          // Flutter's TransitionRoute._handleDragEnd keeps popGestureInProgress == true
          // and reverses animation from 1.0 -> 0.0 after commit; evaluate _isCommitted first
          // so the exit continues seamlessly from the snapshot instead of jumping back to 1.0.
          final rawT = (1.0 - widget.animation.value).clamp(0.0, 1.0);
          final curvedT = Curves.easeOutCubic.transform(rawT);
          final scale =
              lerpDouble(_commitScale, _commitScale - 0.08, curvedT) ??
                  _commitScale;
          final targetDx = _commitDx +
              (_commitRightEdge ? -size.width * 0.16 : size.width * 0.16);
          final dx = lerpDouble(_commitDx, targetDx, curvedT) ?? _commitDx;
          final radius =
              lerpDouble(_commitRadius, 36.0, curvedT) ?? _commitRadius;
          final opacity =
              (1.0 - Curves.easeInOutCubic.transform(rawT)).clamp(0.0, 1.0);
          return Opacity(
            opacity: opacity,
            child: Transform.translate(
              offset: Offset(dx, _commitDy),
              child: Transform.scale(
                scale: scale,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(radius),
                  child: child,
                ),
              ),
            ),
          );
        }

        if (widget.route.popGestureInProgress) {
          final metrics = _computePreviewMetrics(
            size,
            1.0 - widget.animation.value,
          );
          return Transform.translate(
            offset: Offset(metrics.dx, metrics.dy),
            child: Transform.scale(
              scale: metrics.scale,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(metrics.radius),
                child: child,
              ),
            ),
          );
        }

        // 手动点击返回或普通跳转：仅对当前栈顶路由做叠加右滑+淡入淡出，保持底层上页始终可见
        final animVal = widget.animation.value;
        if (animVal >= 1.0) {
          _isCommitted = false;
          _startEvent = null;
          _currentEvent = null;
          return child!;
        }
        return FadeTransition(
          opacity: _fadeTween.animate(widget.animation),
          child: SlideTransition(
            position: _slideTween.animate(widget.animation),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// 适配 Android 预测性返回手势的 BottomSheet 包装器（等比缩放+保持固定树结构防重复弹出）
class PredictiveBackSheetWrapper extends StatefulWidget {
  final Widget child;

  const PredictiveBackSheetWrapper({
    super.key,
    required this.child,
  });

  @override
  State<PredictiveBackSheetWrapper> createState() =>
      _PredictiveBackSheetWrapperState();
}

class _PredictiveBackSheetWrapperState extends State<PredictiveBackSheetWrapper>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final AnimationController _cancelController;
  double _progress = 0.0;
  double _cancelStartProgress = 0.0;
  bool _isActiveGesture = false;

  @override
  void initState() {
    super.initState();
    _cancelController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    )..addListener(() {
        if (!mounted) return;
        setState(() {
          _progress = _cancelStartProgress *
              (1.0 - Curves.easeOutCubic.transform(_cancelController.value));
        });
      });
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancelController.dispose();
    super.dispose();
  }

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) {
    if (backEvent.isButtonEvent || !mounted) return false;
    final route = ModalRoute.of(context);
    if (AppSettingsService.instance.eInkMode.value || route?.isCurrent != true) {
      return false;
    }
    _cancelController.stop();
    _isActiveGesture = true;
    setState(() {
      _progress = backEvent.progress.clamp(0.0, 1.0);
    });
    return true;
  }

  @override
  void handleUpdateBackGestureProgress(PredictiveBackEvent backEvent) {
    if (!_isActiveGesture || !mounted) return;
    setState(() {
      _progress = backEvent.progress.clamp(0.0, 1.0);
    });
  }

  @override
  void handleCommitBackGesture() {
    if (!_isActiveGesture || !mounted) return;
    _isActiveGesture = false;
    if (ModalRoute.of(context)?.isCurrent == true) {
      Navigator.of(context).pop();
    }
  }

  @override
  void handleCancelBackGesture() {
    if (!_isActiveGesture || !mounted) return;
    _isActiveGesture = false;
    _cancelStartProgress = _progress;
    _cancelController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final p = _progress.clamp(0.0, 1.0);
    final scale = 1.0 - 0.05 * p;
    final translateY = 28.0 * p;
    // 始终维持相同的 Transform 包装结构，避免 progress 回到 0 时重挂载 M3EBottomSheet 触发弹出动画
    return Transform.translate(
      offset: Offset(0, translateY),
      child: Transform.scale(
        scale: scale,
        alignment: Alignment.bottomCenter,
        child: widget.child,
      ),
    );
  }
}

/// 带预测性返回缩放手势的 M3E ModalBottomSheet，保持直接返回 M3EBottomSheet 无多余外边距
Future<T?> showPredictiveM3EModalBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  Color? backgroundColor,
  String? barrierLabel,
  double? elevation,
  ShapeBorder? shape,
  Clip? clipBehavior,
  BoxConstraints? constraints,
  Color? barrierColor,
  bool isScrollControlled = true,
  double scrollControlDisabledMaxHeightRatio = 9.0 / 16.0,
  bool useRootNavigator = false,
  bool isDismissible = true,
  bool enableDrag = true,
  bool? showDragHandle,
  bool useSafeArea = true,
  RouteSettings? routeSettings,
  AnimationController? transitionAnimationController,
  Offset? anchorPoint,
  AnimationStyle? sheetAnimationStyle,
  M3EBottomSheetStyle? style,
  M3EMotion? motion,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    scrollControlDisabledMaxHeightRatio: scrollControlDisabledMaxHeightRatio,
    useRootNavigator: useRootNavigator,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    showDragHandle: false,
    useSafeArea: useSafeArea,
    backgroundColor: Colors.transparent,
    barrierColor: barrierColor,
    barrierLabel: barrierLabel,
    elevation: elevation,
    shape: shape,
    clipBehavior: clipBehavior,
    constraints: constraints,
    routeSettings: routeSettings,
    transitionAnimationController: transitionAnimationController,
    anchorPoint: anchorPoint,
    sheetAnimationStyle: sheetAnimationStyle,
    builder: (BuildContext sheetContext) {
      final builtChild = builder(sheetContext);
      final Widget sheet;
      if (builtChild is M3EBottomSheet) {
        if (style != null || backgroundColor != null || elevation != null) {
          sheet = M3EBottomSheet(
            key: builtChild.key,
            style: (builtChild.style ?? style)?.copyWith(
              backgroundColor: backgroundColor,
              elevation: elevation,
              motion: motion,
            ),
            showDragHandle: builtChild.showDragHandle,
            dragHandle: builtChild.dragHandle,
            title: builtChild.title,
            actions: builtChild.actions,
            padding: builtChild.padding,
            backgroundColor: backgroundColor ?? builtChild.backgroundColor,
            animateEntrance: builtChild.animateEntrance,
            child: builtChild.child,
          );
        } else {
          sheet = builtChild;
        }
      } else {
        sheet = M3EBottomSheet(
          style: style?.copyWith(
            backgroundColor: backgroundColor,
            elevation: elevation,
            motion: motion,
          ),
          showDragHandle: showDragHandle ?? false,
          backgroundColor: backgroundColor,
          child: builtChild,
        );
      }
      return PredictiveBackSheetWrapper(child: sheet);
    },
  );
}

/// 适配 Android 预测性返回手势的 Drawer / EndDrawer 包装器（等比缩放+平移）
class PredictiveBackDrawerWrapper extends StatefulWidget {
  final Widget child;
  final bool isEndDrawer;

  const PredictiveBackDrawerWrapper({
    super.key,
    required this.child,
    this.isEndDrawer = false,
  });

  @override
  State<PredictiveBackDrawerWrapper> createState() =>
      _PredictiveBackDrawerWrapperState();
}

class _PredictiveBackDrawerWrapperState extends State<PredictiveBackDrawerWrapper>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final AnimationController _cancelController;
  double _progress = 0.0;
  double _cancelStartProgress = 0.0;
  bool _isActiveGesture = false;

  @override
  void initState() {
    super.initState();
    AppNavigator.activeDrawerDepth.value++;
    _cancelController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    )..addListener(() {
        if (!mounted) return;
        setState(() {
          _progress = _cancelStartProgress *
              (1.0 - Curves.easeOutCubic.transform(_cancelController.value));
        });
      });
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancelController.dispose();
    if (AppNavigator.activeDrawerDepth.value > 0) {
      AppNavigator.activeDrawerDepth.value--;
    }
    super.dispose();
  }

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) {
    if (backEvent.isButtonEvent || !mounted) return false;
    if (AppSettingsService.instance.eInkMode.value) return false;
    final scaffoldState = Scaffold.maybeOf(context);
    final isOpen = widget.isEndDrawer
        ? (scaffoldState?.isEndDrawerOpen ?? false)
        : (scaffoldState?.isDrawerOpen ?? false);
    if (!isOpen) return false;
    _cancelController.stop();
    _isActiveGesture = true;
    setState(() {
      _progress = backEvent.progress.clamp(0.0, 1.0);
    });
    return true;
  }

  @override
  void handleUpdateBackGestureProgress(PredictiveBackEvent backEvent) {
    if (!_isActiveGesture || !mounted) return;
    setState(() {
      _progress = backEvent.progress.clamp(0.0, 1.0);
    });
  }

  @override
  void handleCommitBackGesture() {
    if (!_isActiveGesture || !mounted) return;
    _isActiveGesture = false;
    final scaffoldState = Scaffold.maybeOf(context);
    if (widget.isEndDrawer) {
      scaffoldState?.closeEndDrawer();
    } else {
      scaffoldState?.closeDrawer();
    }
  }

  @override
  void handleCancelBackGesture() {
    if (!_isActiveGesture || !mounted) return;
    _isActiveGesture = false;
    _cancelStartProgress = _progress;
    _cancelController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final p = _progress.clamp(0.0, 1.0);
    final scale = 1.0 - 0.03 * p;
    final translateX = (widget.isEndDrawer ? 56.0 : -56.0) * p;
    return Transform.translate(
      offset: Offset(translateX, 0),
      child: Transform.scale(
        scale: scale,
        alignment:
            widget.isEndDrawer ? Alignment.centerRight : Alignment.centerLeft,
        child: widget.child,
      ),
    );
  }
}
