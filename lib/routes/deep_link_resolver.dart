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
