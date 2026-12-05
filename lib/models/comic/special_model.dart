import 'dart:convert';

T? asT<T>(dynamic value) {
  if (value is T) {
    return value;
  }
  return null;
}

enum ComicSpecialCategory {
  hot,
  monthly,
  isekai,
  other,
}

extension ComicSpecialCategoryExt on ComicSpecialCategory {
  String get label {
    switch (this) {
      case ComicSpecialCategory.hot:
        return '火热专题';
      case ComicSpecialCategory.monthly:
        return '新漫画月刊';
      case ComicSpecialCategory.isekai:
        return '异世界编辑';
      case ComicSpecialCategory.other:
        return '其他专题';
    }
  }

  int get pcCate {
    switch (this) {
      case ComicSpecialCategory.hot:
        return 0;
      case ComicSpecialCategory.monthly:
        return 38;
      case ComicSpecialCategory.isekai:
        return 41;
      case ComicSpecialCategory.other:
        return 3;
    }
  }
}

class ComicSpecialPageResult {
  final List<ComicSpecialModel> items;
  final int total;

  const ComicSpecialPageResult({
    required this.items,
    required this.total,
  });
}

class ComicSpecialModel {
  ComicSpecialModel({
    required this.id,
    required this.title,
    required this.shortTitle,
    this.summary = '',
    required this.createTime,
    required this.cover,
    this.temId = 0,
    this.pageUrl = '',
    this.redirectUrl = '',
    this.openInApp = false,
  });

  factory ComicSpecialModel.fromH5Json(Map<String, dynamic> json) =>
      ComicSpecialModel(
        id: asT<int>(json['id']) ?? 0,
        title: (asT<String>(json['title']) ?? '').trim(),
        shortTitle: (asT<String>(json['short_title']) ?? '').trim(),
        summary: '',
        createTime: _parseCreateTime(json['create_time']),
        cover: (asT<String>(json['cover']) ?? '').trim(),
        temId: 0,
        pageUrl: (asT<String>(json['page_url']) ?? '').trim(),
        redirectUrl: (asT<String>(json['redirectUrl']) ?? '').trim(),
        openInApp: true,
      );

  factory ComicSpecialModel.fromPcJson(Map<String, dynamic> json) {
    final bigCover = (asT<String>(json['big_cover']) ?? '').trim();
    final smallCover = (asT<String>(json['small_cover']) ?? '').trim();
    return ComicSpecialModel(
      id: asT<int>(json['id']) ?? 0,
      title: (asT<String>(json['title']) ?? '').trim(),
      shortTitle: (asT<String>(json['short_title']) ?? '').trim(),
      summary: (asT<String>(json['Summary']) ??
              asT<String>(json['summary']) ??
              '')
          .trim(),
      createTime: _parseCreateTime(json['create_time']),
      cover: bigCover.isNotEmpty ? bigCover : smallCover,
      temId: asT<int>(json['tem_id']) ?? 0,
      pageUrl: (asT<String>(json['page_url']) ?? '').trim(),
      redirectUrl: (asT<String>(json['redirectUrl']) ?? '').trim(),
      openInApp: false,
    );
  }

  int id;
  String title;
  String shortTitle;
  String summary;
  int createTime;
  String cover;
  int temId;
  String pageUrl;
  String redirectUrl;
  bool openInApp;

  String get smallCover => cover;

  String get resolvedWebUrl {
    if (temId == 41 || temId == 49 || temId == 51) {
      return 'https://zt.zaimanhua.com/page?id=$id';
    }
    if (temId == 53) {
      return 'https://zt.zaimanhua.com/public?id=$id';
    }
    if (redirectUrl.trim().isNotEmpty) {
      return redirectUrl.trim();
    }
    if (pageUrl.startsWith('http://') || pageUrl.startsWith('https://')) {
      return pageUrl.trim();
    }
    return 'https://zt.zaimanhua.com/details?id=$id';
  }

  static int _parseCreateTime(dynamic raw) {
    if (raw is int) {
      return raw;
    }
    if (raw is String) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) {
        return 0;
      }
      final asInt = int.tryParse(trimmed);
      if (asInt != null) {
        return asInt;
      }
      final parsed = DateTime.tryParse(trimmed);
      if (parsed != null) {
        return parsed.millisecondsSinceEpoch ~/ 1000;
      }
    }
    return 0;
  }

  @override
  String toString() {
    return jsonEncode(this);
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'title': title,
        'short_title': shortTitle,
        'summary': summary,
        'create_time': createTime,
        'cover': cover,
        'tem_id': temId,
        'page_url': pageUrl,
        'redirectUrl': redirectUrl,
        'open_in_app': openInApp,
      };
}

List<ComicSpecialModel> get kOtherStaticSpecialItems => <ComicSpecialModel>[
      ComicSpecialModel(
        id: -1,
        title: '再漫画2026春原创漫画征稿季',
        shortTitle: '2026春原创漫画征稿季',
        summary: '再漫画2026春原创漫画征稿季，致力于让原创漫画持续被关注。',
        createTime: 0,
        cover:
            'https://images.zaimanhua.com/special_subject/16/ad84df30a45947a292be57d46cc5f232.jpg',
        redirectUrl: 'https://yuanchuang.zaimanhua.com/2026spring/',
        openInApp: false,
      ),
      ComicSpecialModel(
        id: -2,
        title: '2025冬原创漫画征稿季',
        shortTitle: '2025冬原创漫画征稿季',
        summary: '致力于让原创漫画持续被关注',
        createTime: 0,
        cover: 'https://zt.zaimanhua.com/static/2025-CE0-UG2U.jpg',
        redirectUrl: 'https://luck-draw.zaimanhua.com/',
        openInApp: false,
      ),
      ComicSpecialModel(
        id: -3,
        title: '游戏王历史：从零开始的环境之旅',
        shortTitle: '游戏王历史：从零开始的环境之旅',
        summary: '但愿旅途没有终点…',
        createTime: 0,
        cover: 'https://zt.zaimanhua.com/static/yxw-B_AY0yL0.jpg',
        redirectUrl: 'https://zt.zaimanhua.com/game_king',
        openInApp: false,
      ),
    ];

Map<String, int> buildH5TitleIdMap(List<ComicSpecialModel> h5Items) {
  final map = <String, int>{};
  for (final item in h5Items) {
    if (item.id <= 0) {
      continue;
    }
    final shortKey = item.shortTitle.trim().toLowerCase();
    if (shortKey.isNotEmpty) {
      map.putIfAbsent(shortKey, () => item.id);
    }
  }
  for (final item in h5Items) {
    if (item.id <= 0) {
      continue;
    }
    final titleKey = item.title.trim().toLowerCase();
    if (titleKey.isNotEmpty) {
      map[titleKey] = item.id;
    }
  }
  return map;
}

List<ComicSpecialModel> resolveMonthlySpecialItems({
  required List<ComicSpecialModel> pcItems,
  required Map<String, int> h5TitleToId,
}) {
  return pcItems.map((pcItem) {
    final titleKey = pcItem.title.trim().toLowerCase();
    final shortKey = pcItem.shortTitle.trim().toLowerCase();
    final h5Id = h5TitleToId[titleKey] ?? h5TitleToId[shortKey];
    if (h5Id != null && h5Id > 0) {
      return ComicSpecialModel(
        id: h5Id,
        title: pcItem.title,
        shortTitle: pcItem.shortTitle,
        summary: pcItem.summary,
        createTime: pcItem.createTime,
        cover: pcItem.cover,
        temId: pcItem.temId,
        pageUrl: pcItem.pageUrl,
        redirectUrl: pcItem.redirectUrl,
        openInApp: true,
      );
    }
    return ComicSpecialModel(
      id: pcItem.id,
      title: pcItem.title,
      shortTitle: pcItem.shortTitle,
      summary: pcItem.summary,
      createTime: pcItem.createTime,
      cover: pcItem.cover,
      temId: pcItem.temId,
      pageUrl: pcItem.pageUrl,
      redirectUrl: pcItem.redirectUrl,
      openInApp: false,
    );
  }).toList();
}
