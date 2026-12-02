import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zai_m3e/app/log.dart';
import 'package:get/get.dart';

class NovelHorizontalReader extends StatefulWidget {
  final String text;
  final String chapterTitle;
  final TextStyle? headerStyle;
  final EdgeInsets? padding;
  final TextStyle style;
  final PageController? controller;
  final bool reverse;
  final ScrollPhysics? physics;
  final Function(int index, int max)? onPageChanged;
  const NovelHorizontalReader(
    this.text, {
    this.chapterTitle = "",
    this.headerStyle,
    required this.style,
    this.controller,
    this.padding,
    this.reverse = false,
    this.physics,
    this.onPageChanged,
    super.key,
  });

  @visibleForTesting
  static List<List<String>> splitText(ComputeParameter parameter) =>
      _NovelHorizontalReaderState.splitText(parameter);

  @override
  State<NovelHorizontalReader> createState() => _NovelHorizontalReaderState();
}

class _NovelHorizontalReaderState extends State<NovelHorizontalReader>
    with WidgetsBindingObserver {
  List<List<String>> textPages = [];
  Size _lastSize = const Size(0, 0);
  TextStyle textStyle = const TextStyle();
  double maxWidth = 500;
  double maxHeight = 800;
  String text = "";
  double fontHieght = 16.0;
  EdgeInsets padding = EdgeInsets.zero;

  int index = 0;
  int _layoutVersion = 0;

  bool _hasLayoutStyleChanged(TextStyle a, TextStyle b) {
    return a.fontFamily != b.fontFamily ||
        a.fontSize != b.fontSize ||
        a.height != b.height ||
        a.fontWeight != b.fontWeight ||
        a.letterSpacing != b.letterSpacing;
  }

  @override
  void initState() {
    super.initState();
    _lastSize = Get.size;
    WidgetsBinding.instance.addObserver(this);
    resetText();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    if (_lastSize != Get.size) {
      _lastSize = Get.size;
      resetText();
    }
  }

  void resetText() {
    text = widget.text;
    textStyle = widget.style;

    padding = widget.padding ?? EdgeInsets.zero;
    maxWidth = Get.width - padding.left - padding.right;
    maxHeight = Get.height -
        //AppStyle.statusBarHeight -
        //AppStyle.bottomBarHeight -
        padding.top -
        padding.bottom;
    if (text.isEmpty) {
      setState(() {
        textPages = [];
      });
      return;
    }
    initText();
  }

  @override
  void didUpdateWidget(covariant NovelHorizontalReader oldWidget) {
    super.didUpdateWidget(oldWidget);
    final textChanged = widget.text != oldWidget.text;
    final titleChanged = widget.chapterTitle != oldWidget.chapterTitle;
    final paddingChanged = widget.padding != oldWidget.padding;
    final styleLayoutChanged =
        _hasLayoutStyleChanged(widget.style, oldWidget.style);
    final headerLayoutChanged =
        widget.headerStyle?.fontSize != oldWidget.headerStyle?.fontSize ||
            widget.headerStyle?.height != oldWidget.headerStyle?.height;

    if (textChanged || titleChanged) {
      index = 0;
      setState(() {
        textPages = [];
      });
    }
    if (textChanged ||
        titleChanged ||
        paddingChanged ||
        styleLayoutChanged ||
        headerLayoutChanged) {
      resetText();
    }
  }

  TextStyle _buildTitleStyle(TextStyle base) {
    final fontSize = (base.fontSize ?? 16).toDouble();
    return base.copyWith(
      fontSize: fontSize + 6,
      fontWeight: FontWeight.w700,
      height: 1.35,
    );
  }

  /// 分割文本
  Future initText() async {
    final layoutVersion = ++_layoutVersion;
    var startTime = DateTime.now().millisecondsSinceEpoch;
    var fontSize = (textStyle.fontSize ?? 16).toDouble();
    var lineHeight = textStyle.height ?? 1.5;
    final fontFamily = textStyle.fontFamily;
    // 计算出出各个类型的大小
    Size chineseCharSize = calcFontSize("中",
        fontFamily: fontFamily,
        fontSize: fontSize.toDouble(),
        lineHeight: lineHeight);
    fontHieght = chineseCharSize.height;
    Size englishCharSize = calcFontSize("z",
        fontFamily: fontFamily,
        fontSize: fontSize.toDouble(),
        lineHeight: lineHeight);
    Size symbolCharSize = calcFontSize(",",
        fontFamily: fontFamily,
        fontSize: fontSize.toDouble(),
        lineHeight: lineHeight);
    Size spaceCharSize = calcFontSize(" ",
        fontFamily: fontFamily,
        fontSize: fontSize.toDouble(),
        lineHeight: lineHeight);

    double titleBlockHeight = 0.0;
    double headerBlockHeight = 0.0;
    if (widget.chapterTitle.isNotEmpty) {
      final titlePainter = TextPainter(
        text: TextSpan(
          text: widget.chapterTitle,
          style: _buildTitleStyle(textStyle),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: maxWidth);
      titleBlockHeight = titlePainter.height + 16.0;
      titlePainter.dispose();

      final headerPainter = TextPainter(
        text: TextSpan(
          text: widget.chapterTitle,
          style: widget.headerStyle ??
              TextStyle(fontSize: 12, height: 1.0, color: textStyle.color),
        ),
        maxLines: 1,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: maxWidth);
      headerBlockHeight = headerPainter.height + 8.0;
      headerPainter.dispose();
    }

    // 计算可渲染的最大行数
    int firstPageMaxLine = math.max(
      1,
      ((maxHeight - titleBlockHeight) / chineseCharSize.height).floor(),
    );
    int maxLine = math.max(
      1,
      ((maxHeight - headerBlockHeight) / chineseCharSize.height).floor(),
    );
    // 在新线程中进行分页

    var pages = await compute(
      splitText,
      ComputeParameter(
        content: text,
        fontSize: fontSize.toDouble(),
        width: maxWidth,
        firstPageMaxLine: firstPageMaxLine,
        maxLine: maxLine,
        lineHeight: lineHeight,
        chineseWidth: chineseCharSize.width,
        englishWidth: englishCharSize.width,
        symbolWidth: symbolCharSize.width,
        spaceWidth: spaceCharSize.width,
      ),
    );
    Log.d("耗时:${DateTime.now().millisecondsSinceEpoch - startTime}ms");
    Log.d("页数:${pages.length}");
    if (!mounted || layoutVersion != _layoutVersion) return;
    final clampedIndex = pages.isEmpty ? 0 : index.clamp(0, pages.length - 1);
    final indexChanged = clampedIndex != index;
    index = clampedIndex;
    widget.onPageChanged?.call(index, pages.length);
    setState(() {
      textPages = pages;
    });
    if (indexChanged && (widget.controller?.hasClients ?? false)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && (widget.controller?.hasClients ?? false)) {
          widget.controller!.jumpToPage(index);
        }
      });
    }
  }

  /// 文本处理、分页
  /// 由于TextPainter.layout无法在isolate中使用，且计算极其耗时，所以手动写一个处理方法
  /// 处理一段12万字的文本，TextPainter.layout需要耗时16000ms左右；此方法则可以到1600ms，且能用isolate
  /// 该方法还不是很完善，符号换行等还未实现，速度也可以再优化
  static List<List<String>> splitText(
    ComputeParameter parameter,
  ) {
    var str = parameter.content;

    Log.w("字数:${str.length}");

    // 定义正则表达式（匹配中文字符、英文单词、符号、全角符号、数字串）
    //RegExp reg = RegExp(r"([\u4e00-\u9fa5]|\b\w+\b|\x20|　|\S|\p{Han}|\n)");
    RegExp reg = RegExp(r"([^\x00-\xff]|\b\w+\b|\p{P}|\x20|\S|\u3000|\n)");

    // 使用正则表达式分割字符串
    List<String> resultList =
        reg.allMatches(str).map((match) => match.group(0) ?? "").toList();
    List<CharInfo> chars = [];
    final chineseExp = RegExp(r"[^\x00-\xff]");
    final wordExp = RegExp(r"\w+");

    final symbolExp = RegExp(r"\p{P}");

    final newLineExp = RegExp(r"\n");

    for (var item in resultList) {
      if (chineseExp.hasMatch(item)) {
        chars.add(
          CharInfo(
            text: item,
            width: parameter.chineseWidth,
            type: CharType.chinese,
          ),
        );
        continue;
      }
      if (wordExp.hasMatch(item)) {
        chars.add(
          CharInfo(
              text: item,
              width: parameter.englishWidth * item.length,
              type: CharType.word),
        );
        continue;
      }
      if (newLineExp.hasMatch(item)) {
        chars.add(
          CharInfo(text: "", width: 0, type: CharType.newline),
        );
        continue;
      }
      if (item == " ") {
        chars.add(
          CharInfo(
            text: item,
            width: parameter.spaceWidth,
            type: CharType.symbol,
          ),
        );
        continue;
      }
      if (symbolExp.hasMatch(item)) {
        chars.add(
          CharInfo(
              text: item, width: parameter.symbolWidth, type: CharType.symbol),
        );
        continue;
      }

      chars.add(
        CharInfo(
          text: item,
          width: parameter.symbolWidth,
          type: CharType.symbol,
        ),
      );
    }

    //开始分页
    List<String> rows = [];
    List<List<String>> pages = [];
    String rowStr = "";
    double rowWidth = 0;
    int currentMaxLine() =>
        pages.isEmpty ? parameter.firstPageMaxLine : parameter.maxLine;

    for (var item in chars) {
      //是否超出了最大行数
      if (rows.length >= currentMaxLine()) {
        pages.add(rows);
        rows = [];
      }
      //新行
      if (item.type == CharType.newline) {
        rows.add(rowStr);
        rowStr = "";
        rowWidth = 0;
        //rowStr += item.text;
        continue;
      }
      //是否超出了最大宽度
      if ((rowWidth + item.width) > parameter.width) {
        rows.add(rowStr);
        rowStr = "";
        rowWidth = 0;
        if (rows.length >= currentMaxLine()) {
          pages.add(rows);
          rows = [];
        }
      }
      rowStr += item.text;
      rowWidth += item.width;
    }
    if (rows.length >= currentMaxLine()) {
      pages.add(rows);
      rows = [];
    }
    if (rowStr.isNotEmpty || rows.isEmpty) {
      rows.add(rowStr);
    }
    pages.add(rows);
    if (pages.length == 1 &&
        pages.first.length == 1 &&
        pages.first.first.isEmpty) {
      return [];
    }
    return pages;
  }

  /// 计算文字大小
  Size calcFontSize(
    String text, {
    String? fontFamily,
    required double fontSize,
    required double lineHeight,
  }) {
    TextPainter textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: fontFamily,
          fontSize: fontSize,
          height: lineHeight,
          locale: PlatformDispatcher.instance.locale,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    );
    textPainter.layout(maxWidth: 200);
    final size = textPainter.size;
    textPainter.dispose();
    return size;
  }

  @override
  Widget build(BuildContext context) {
    return textPages.isEmpty
        ? Center(
            child: Text(
              "加载中...",
              style: widget.style,
            ),
          )
        : PageView.builder(
            controller: widget.controller,
            reverse: widget.reverse,
            physics: widget.physics,
            itemCount: textPages.length,
            onPageChanged: (e) {
              index = e;
              widget.onPageChanged?.call(e, textPages.length);
            },
            itemBuilder: (_, i) {
              final paintBody = CustomPaint(
                isComplex: true,
                painter: NovelTextPainter(
                  textPages[i],
                  style: widget.style,
                  fontHieght: fontHieght,
                ),
              );
              if (widget.chapterTitle.isEmpty) {
                return RepaintBoundary(
                  child: Container(
                    padding: widget.padding ?? EdgeInsets.zero,
                    child: paintBody,
                  ),
                );
              }
              return RepaintBoundary(
                child: Container(
                  padding: widget.padding ?? EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (i == 0) ...[
                        Text(
                          widget.chapterTitle,
                          style: _buildTitleStyle(widget.style),
                        ),
                        const SizedBox(height: 16),
                      ] else
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            widget.chapterTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: widget.headerStyle ??
                                TextStyle(
                                  fontSize: 12,
                                  height: 1.0,
                                  color:
                                      widget.style.color?.withValues(alpha: .6),
                                ),
                          ),
                        ),
                      Expanded(
                        child: SizedBox(
                          width: double.infinity,
                          child: paintBody,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
  }
}

class NovelTextPainter extends CustomPainter {
  final TextStyle style;
  final double fontHieght;
  final List<String> text;
  NovelTextPainter(
    this.text, {
    required this.style,
    required this.fontHieght,
  });
  @override
  void paint(Canvas canvas, Size size) {
    var startTime = DateTime.now().millisecondsSinceEpoch;

    var i = 0;
    for (var item in text) {
      TextSpan textSpan = TextSpan(
        text: item,
        style: style,
      );

      final textPainter = TextPainter(
        text: textSpan,
        maxLines: 1,
        textAlign: TextAlign.justify,
        textDirection: TextDirection.ltr,
      );
      textPainter.layout(maxWidth: size.width);

      final offset = Offset(0, i * fontHieght);
      textPainter.paint(canvas, offset);
      textPainter.dispose();

      i++;
    }
    Log.d("绘制单页耗时:${DateTime.now().millisecondsSinceEpoch - startTime}ms");
  }

  @override
  bool shouldRepaint(covariant NovelTextPainter oldDelegate) {
    return oldDelegate.style != style ||
        oldDelegate.text != text ||
        oldDelegate.fontHieght != fontHieght;
  }
}

enum CharType {
  //中文及全角符号
  chinese,
  //单词
  word,
  //数字
  number,
  //符号
  symbol,
  //换行符
  newline
}

class CharInfo {
  CharType type;
  String text;
  double width;
  CharInfo({
    required this.text,
    required this.width,
    required this.type,
  });
  @override
  String toString() {
    return "($type,$width,$text)";
  }
}

class ComputeParameter {
  String content;
  double width;
  double fontSize;
  double lineHeight;
  int firstPageMaxLine;
  int maxLine;
  double chineseWidth;
  double englishWidth;
  double symbolWidth;
  double spaceWidth;
  ComputeParameter({
    required this.content,
    required this.fontSize,
    required this.width,
    int? firstPageMaxLine,
    required this.maxLine,
    required this.lineHeight,
    required this.chineseWidth,
    required this.englishWidth,
    required this.symbolWidth,
    required this.spaceWidth,
  }) : firstPageMaxLine = firstPageMaxLine ?? maxLine;
}
