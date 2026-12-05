enum DeepLinkTargetType {
  comicById,
  comicByPy,
  novelById,
  newsById,
  webFallback,
}

class DeepLinkTarget {
  final DeepLinkTargetType type;
  final int? id;
  final String? comicPy;
  final String? url;

  const DeepLinkTarget._({
    required this.type,
    this.id,
    this.comicPy,
    this.url,
  });

  const DeepLinkTarget.comicById(int id)
      : this._(type: DeepLinkTargetType.comicById, id: id);

  const DeepLinkTarget.comicByPy(String comicPy)
      : this._(type: DeepLinkTargetType.comicByPy, comicPy: comicPy);

  const DeepLinkTarget.novelById(int id)
      : this._(type: DeepLinkTargetType.novelById, id: id);

  const DeepLinkTarget.newsById(int id)
      : this._(type: DeepLinkTargetType.newsById, id: id);

  const DeepLinkTarget.webFallback(String url)
      : this._(type: DeepLinkTargetType.webFallback, url: url);
}

class DeepLinkResolver {
  static const String _supportedHost = 'm.zaimanhua.com';

  static DeepLinkTarget? resolve(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        uri.host.toLowerCase() != _supportedHost ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      return null;
    }

    var effectiveUri = uri;
    if ((uri.path.isEmpty || uri.path == '/') &&
        uri.fragment.startsWith('/pages/')) {
      final hashUri = Uri.tryParse('https://$_supportedHost${uri.fragment}');
      if (hashUri != null) {
        effectiveUri = hashUri;
      }
    }

    var path = effectiveUri.path.toLowerCase();
    while (path.length > 1 && path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    final query = effectiveUri.queryParameters;

    if (path == '/pages/comic/detail' || path == '/pages/comic/info') {
      final id = _parsePositiveInt(query['id'] ?? query['comic_id']);
      if (id != null) {
        return DeepLinkTarget.comicById(id);
      }
      final comicPy = (query['name'] ?? query['comic_py'] ?? '').trim();
      if (comicPy.isNotEmpty) {
        return DeepLinkTarget.comicByPy(comicPy);
      }
    } else if (path == '/pages/qing/detail' || path == '/pages/novel/detail') {
      final id = _parsePositiveInt(query['id'] ?? query['novel_id']);
      if (id != null) {
        return DeepLinkTarget.novelById(id);
      }
    } else if (path == '/pages/news/detail') {
      final id = _parsePositiveInt(query['id'] ?? query['news_id']);
      if (id != null) {
        return DeepLinkTarget.newsById(id);
      }
    }

    return DeepLinkTarget.webFallback(uri.toString());
  }

  static const Set<String> _comicWebHosts = {
    'manhua.zaimanhua.com',
    'www.zaimanhua.com',
  };

  static const Set<String> _novelWebHosts = {
    'xs.zaimanhua.com',
    'qxs.zaimanhua.com',
    'qingxiaoshuo.zaimanhua.com',
    'novel.zaimanhua.com',
  };

  /// 解析内置浏览器中可跳转到应用内漫画/轻小说详情页的链接
  static DeepLinkTarget? resolveInAppDetail(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) {
      return null;
    }

    final mobileTarget = resolve(trimmed);
    if (mobileTarget != null &&
        (mobileTarget.type == DeepLinkTargetType.comicById ||
            mobileTarget.type == DeepLinkTargetType.comicByPy ||
            mobileTarget.type == DeepLinkTargetType.novelById)) {
      return mobileTarget;
    }

    final uri = Uri.tryParse(trimmed);
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
      return null;
    }

    final host = uri.host.toLowerCase();
    final segments = uri.pathSegments
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final lowerSegments = segments.map((s) => s.toLowerCase()).toList();
    final query = uri.queryParameters;

    if (_novelWebHosts.contains(host) ||
        (host == 'www.zaimanhua.com' &&
            lowerSegments.isNotEmpty &&
            (lowerSegments[0] == 'novel' || lowerSegments[0] == 'qing'))) {
      final novelTarget = _resolveNovelWebUri(
        segments: segments,
        lowerSegments: lowerSegments,
        query: query,
      );
      if (novelTarget != null) {
        return novelTarget;
      }
    }

    if (_comicWebHosts.contains(host)) {
      final comicTarget = _resolveComicWebUri(
        host: host,
        segments: segments,
        lowerSegments: lowerSegments,
        query: query,
      );
      if (comicTarget != null) {
        return comicTarget;
      }
    }

    return null;
  }

  static DeepLinkTarget? _resolveComicWebUri({
    required String host,
    required List<String> segments,
    required List<String> lowerSegments,
    required Map<String, String> query,
  }) {
    if (segments.length >= 2) {
      final head = lowerSegments[0];
      if (head == 'details' || head == 'detail' || head == 'comic') {
        final id = _parsePositiveInt(segments[1]);
        if (id != null) {
          return DeepLinkTarget.comicById(id);
        }
        if (host == 'manhua.zaimanhua.com' && head != 'comic') {
          final py = _stripHtmlSuffix(segments[1]);
          if (py.isNotEmpty) {
            return DeepLinkTarget.comicByPy(py);
          }
        }
      } else if ((head == 'manhua' || head == 'comic') &&
          segments.length >= 3 &&
          (lowerSegments[1] == 'details' || lowerSegments[1] == 'detail')) {
        final id = _parsePositiveInt(segments[2]);
        if (id != null) {
          return DeepLinkTarget.comicById(id);
        }
      } else if (head == 'info' && host == 'manhua.zaimanhua.com') {
        final slug = _stripHtmlSuffix(segments[1]);
        final id = _parsePositiveInt(slug);
        if (id != null) {
          return DeepLinkTarget.comicById(id);
        }
        if (slug.isNotEmpty) {
          return DeepLinkTarget.comicByPy(slug);
        }
      }
    }

    if (lowerSegments.isNotEmpty &&
        (lowerSegments.last == 'detail' || lowerSegments.last == 'details')) {
      final id = _parsePositiveInt(query['id'] ?? query['comic_id']);
      if (id != null) {
        return DeepLinkTarget.comicById(id);
      }
    }

    return null;
  }

  static DeepLinkTarget? _resolveNovelWebUri({
    required List<String> segments,
    required List<String> lowerSegments,
    required Map<String, String> query,
  }) {
    if (segments.length >= 2) {
      final head = lowerSegments[0];
      if (head == 'detail' ||
          head == 'details' ||
          head == 'novel' ||
          head == 'qing' ||
          head == 'info') {
        final candidate = _stripHtmlSuffix(segments[1]);
        final id = _parsePositiveInt(candidate);
        if (id != null) {
          return DeepLinkTarget.novelById(id);
        }
        if (segments.length >= 3 &&
            (lowerSegments[1] == 'detail' || lowerSegments[1] == 'details')) {
          final nestedId = _parsePositiveInt(_stripHtmlSuffix(segments[2]));
          if (nestedId != null) {
            return DeepLinkTarget.novelById(nestedId);
          }
        }
      }
    }

    if (lowerSegments.isNotEmpty &&
        (lowerSegments.last == 'detail' || lowerSegments.last == 'details')) {
      final id = _parsePositiveInt(query['id'] ?? query['novel_id']);
      if (id != null) {
        return DeepLinkTarget.novelById(id);
      }
    }

    return null;
  }

  static String _stripHtmlSuffix(String value) {
    final trimmed = value.trim();
    if (trimmed.toLowerCase().endsWith('.html')) {
      return trimmed.substring(0, trimmed.length - 5).trim();
    }
    return trimmed;
  }

  static int? _parsePositiveInt(String? value) {
    if (value == null) {
      return null;
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null || parsed <= 0) {
      return null;
    }
    return parsed;
  }
}
