import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:zai_m3e/app/log.dart';
import 'package:zai_m3e/models/comic/search_item.dart';

class ZmhSearchTag {
  final int tagId;
  final String name;
  final int bit;
  final int count;

  const ZmhSearchTag({
    required this.tagId,
    required this.name,
    required this.bit,
    required this.count,
  });

  factory ZmhSearchTag.fromJson(Map<String, dynamic> json) => ZmhSearchTag(
        tagId: (json['tagId'] as num).toInt(),
        name: json['name']?.toString() ?? '',
        bit: (json['bit'] as num).toInt(),
        count: (json['count'] as num?)?.toInt() ?? 0,
      );
}

class ZmhManifestAsset {
  final String path;
  final String sha256;
  final int bytes;

  const ZmhManifestAsset({
    required this.path,
    required this.sha256,
    required this.bytes,
  });

  factory ZmhManifestAsset.fromJson(Map<String, dynamic> json) =>
      ZmhManifestAsset(
        path: json['path']?.toString() ?? '',
        sha256: json['sha256']?.toString() ?? '',
        bytes: (json['bytes'] as num?)?.toInt() ?? 0,
      );
}

class ZmhMetaShard {
  final int count;
  final String sep;
  final Int32List ids;
  final int tagWordCount;
  final Uint32List tagBits;
  final Uint8List flags;
  final Uint32List titlesOffsets;
  final Uint8List titlesPool;
  final Uint32List coverBaseOffsets;
  final Uint8List coverBasePool;
  final Uint16List coverBaseIds;
  final Uint32List coverPathsOffsets;
  final Uint8List coverPathsPool;
  final Uint32List authorIdsOffsets;
  final Uint16List authorIdsPool;
  final Uint32List aliasesOffsets;
  final Uint8List aliasesPool;

  const ZmhMetaShard({
    required this.count,
    required this.sep,
    required this.ids,
    required this.tagWordCount,
    required this.tagBits,
    required this.flags,
    required this.titlesOffsets,
    required this.titlesPool,
    required this.coverBaseOffsets,
    required this.coverBasePool,
    required this.coverBaseIds,
    required this.coverPathsOffsets,
    required this.coverPathsPool,
    required this.authorIdsOffsets,
    required this.authorIdsPool,
    required this.aliasesOffsets,
    required this.aliasesPool,
  });
}

class ZmhAuthorsDict {
  final int count;
  final Uint16List ids;
  final Uint32List namesOffsets;
  final Uint8List namesPool;

  const ZmhAuthorsDict({
    required this.count,
    required this.ids,
    required this.namesOffsets,
    required this.namesPool,
  });
}

class ZmhNgramDict {
  final int version;
  final int n;
  final int count;
  final Uint32List keys;
  final List<int> shardIds;
  final Uint32List offsets;
  final List<int> lengths;
  final List<int> dfs;

  const ZmhNgramDict({
    required this.version,
    required this.n,
    required this.count,
    required this.keys,
    required this.shardIds,
    required this.offsets,
    required this.lengths,
    required this.dfs,
  });
}

class _PooledStrings {
  final Uint32List offsets;
  final Uint8List pool;
  final int nextOffset;

  const _PooledStrings({
    required this.offsets,
    required this.pool,
    required this.nextOffset,
  });
}

class _TagMask {
  final int wordIndex;
  final int mask;

  const _TagMask(this.wordIndex, this.mask);
}

class ZmhSearchIndexState {
  final int totalCount;
  final String metaSep;
  final int metaShardDocs;
  final int? metaShardShift;
  final int metaShardMask;
  final List<ZmhMetaShard> metaShards;
  final Int32List metaIds;
  final int metaTagWordCount;
  final Uint32List metaTagBits;
  final Uint8List metaFlags;
  final List<ZmhSearchTag> tags;
  final List<ZmhSearchTag?> tagByBit;
  final Map<int, String> authorNameById;
  final ZmhNgramDict dict;
  final List<ZmhManifestAsset> indexShards;
  final Map<int, Uint8List> indexCache = {};
  final Map<int, Future<Uint8List>> _indexInflight = {};

  final Uint16List _counts;
  final Float32List _scores;
  final List<int> _touched = [];

  String? _cachedQueryKey;
  Int32List? _cachedDocIds;

  ZmhSearchIndexState({
    required this.totalCount,
    required this.metaSep,
    required this.metaShardDocs,
    required this.metaShardShift,
    required this.metaShardMask,
    required this.metaShards,
    required this.metaIds,
    required this.metaTagWordCount,
    required this.metaTagBits,
    required this.metaFlags,
    required this.tags,
    required this.tagByBit,
    required this.authorNameById,
    required this.dict,
    required this.indexShards,
  })  : _counts = Uint16List(totalCount),
        _scores = Float32List(totalCount);

  static ZmhSearchIndexState build({
    required int totalCount,
    required int metaShardDocs,
    required List<ZmhSearchTag> tags,
    required ZmhAuthorsDict authorsDict,
    required ZmhNgramDict ngramDict,
    required List<ZmhMetaShard> metaShards,
    required List<ZmhManifestAsset> indexShards,
  }) {
    final maxBit = tags.fold<int>(-1, (prev, t) => math.max(prev, t.bit));
    final tagByBit = List<ZmhSearchTag?>.filled(maxBit + 1, null);
    for (final tag in tags) {
      if (tag.bit >= 0 && tag.bit < tagByBit.length) {
        tagByBit[tag.bit] = tag;
      }
    }

    final authorNameById = <int, String>{};
    for (var i = 0; i < authorsDict.count; i++) {
      final id = authorsDict.ids[i];
      final name = ZmhSearchIndexService.decodeSlice(
        authorsDict.namesPool,
        authorsDict.namesOffsets,
        i,
      );
      if (name.isNotEmpty) {
        authorNameById[id] = name;
      }
    }

    final metaIds = Int32List(totalCount);
    final metaFlags = Uint8List(totalCount);
    var tagWordCount = 0;
    var sep = '';
    for (final shard in metaShards) {
      if (sep.isEmpty) sep = shard.sep;
      if (tagWordCount == 0) tagWordCount = shard.tagWordCount;
    }
    final metaTagBits = Uint32List(totalCount * tagWordCount);
    var offset = 0;
    for (final shard in metaShards) {
      metaIds.setRange(offset, offset + shard.count, shard.ids);
      metaFlags.setRange(offset, offset + shard.count, shard.flags);
      if (tagWordCount > 0 && shard.count > 0) {
        metaTagBits.setRange(
          offset * tagWordCount,
          (offset + shard.count) * tagWordCount,
          shard.tagBits,
        );
      }
      offset += shard.count;
    }

    final shift = _computePowerOfTwoShift(metaShardDocs);
    final mask = shift == null ? 0 : metaShardDocs - 1;

    return ZmhSearchIndexState(
      totalCount: totalCount,
      metaSep: sep.isEmpty ? ' ' : sep,
      metaShardDocs: metaShardDocs,
      metaShardShift: shift,
      metaShardMask: mask,
      metaShards: metaShards,
      metaIds: metaIds,
      metaTagWordCount: tagWordCount,
      metaTagBits: metaTagBits,
      metaFlags: metaFlags,
      tags: tags,
      tagByBit: tagByBit,
      authorNameById: authorNameById,
      dict: ngramDict,
      indexShards: indexShards,
    );
  }

  static int? _computePowerOfTwoShift(int value) {
    if (value <= 0 || (value & (value - 1)) != 0) {
      return null;
    }
    var shift = 0;
    var v = value;
    while (v > 1) {
      v >>= 1;
      shift++;
    }
    return shift;
  }

  int _shardIndex(int doc) {
    final shift = metaShardShift;
    return shift != null ? (doc >> shift) : (doc ~/ metaShardDocs);
  }

  int _localIndex(int doc, int shardIdx) {
    return metaShardShift != null
        ? (doc & metaShardMask)
        : (doc - shardIdx * metaShardDocs);
  }
}

/// 本地移植自 https://zmh.shadows.de5.net 的全量漫画离线索引检索引擎
class ZmhSearchIndexService extends GetxService {
  static ZmhSearchIndexService get instance =>
      Get.find<ZmhSearchIndexService>();

  static const String baseUrl = 'https://zmh.shadows.de5.net';
  static final RegExp _nonWordRegExp = RegExp(r'[^\p{L}\p{N}]+', unicode: true);
  static final RegExp _wsRegExp = RegExp(r'\s+');

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 60),
    ),
  );

  final RxBool isLoading = false.obs;
  final RxBool isReady = false.obs;
  final RxString statusText = ''.obs;
  final RxString errorMessage = ''.obs;
  final RxList<ZmhSearchTag> tags = <ZmhSearchTag>[].obs;

  ZmhSearchIndexState? _state;
  Future<void>? _loadFuture;
  Directory? _cacheDir;

  /// 按需加载全量搜索索引（已就绪则直接返回）
  Future<void> ensureLoaded({bool forceRefresh = false}) async {
    if (!forceRefresh && _state != null && isReady.value) {
      return;
    }
    if (!forceRefresh && _loadFuture != null) {
      return _loadFuture!;
    }
    final completer = _loadIndexInternal(forceRefresh: forceRefresh);
    _loadFuture = completer;
    try {
      await completer;
    } finally {
      if (identical(_loadFuture, completer)) {
        _loadFuture = null;
      }
    }
  }

  Future<void> _loadIndexInternal({required bool forceRefresh}) async {
    isLoading.value = true;
    errorMessage.value = '';
    statusText.value = '加载索引清单…';

    try {
      final cacheDir = await _getCacheDir();
      final manifestRes = await _dio.get<dynamic>(
        '/assets/manifest.json',
        options: Options(
          responseType: ResponseType.json,
          headers: forceRefresh ? {'Cache-Control': 'no-cache'} : null,
        ),
      );
      final rawManifest = manifestRes.data;
      final Map<String, dynamic> manifest = rawManifest is String
          ? Map<String, dynamic>.from(jsonDecode(rawManifest) as Map)
          : Map<String, dynamic>.from(rawManifest as Map);

      final stats = Map<String, dynamic>.from(manifest['stats'] as Map);
      final totalCount = (stats['count'] as num).toInt();
      final metaShardDocs =
          (stats['metaShardDocs'] as num?)?.toInt() ?? totalCount;
      final assetsMap = Map<String, dynamic>.from(manifest['assets'] as Map);

      final tagsAsset = ZmhManifestAsset.fromJson(
        Map<String, dynamic>.from(assetsMap['tags'] as Map),
      );
      final dictAsset = ZmhManifestAsset.fromJson(
        Map<String, dynamic>.from(assetsMap['dict'] as Map),
      );
      final authorsAsset = ZmhManifestAsset.fromJson(
        Map<String, dynamic>.from(assetsMap['authors'] as Map),
      );

      final rawMetaShards = assetsMap['metaShards'];
      final List<ZmhManifestAsset> metaAssets;
      if (rawMetaShards is List && rawMetaShards.isNotEmpty) {
        metaAssets = rawMetaShards
            .map((e) => ZmhManifestAsset.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ))
            .toList();
      } else if (assetsMap['meta'] != null) {
        metaAssets = [
          ZmhManifestAsset.fromJson(
            Map<String, dynamic>.from(assetsMap['meta'] as Map),
          ),
        ];
      } else {
        throw Exception('manifest 缺少 meta/metaShards');
      }

      final rawIndexShards = assetsMap['indexShards'];
      final List<ZmhManifestAsset> indexAssets;
      if (rawIndexShards is List && rawIndexShards.isNotEmpty) {
        indexAssets = rawIndexShards
            .map((e) => ZmhManifestAsset.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ))
            .toList();
      } else if (assetsMap['index'] != null) {
        indexAssets = [
          ZmhManifestAsset.fromJson(
            Map<String, dynamic>.from(assetsMap['index'] as Map),
          ),
        ];
      } else {
        throw Exception('manifest 缺少 index/indexShards');
      }

      final validHashes = <String>{
        tagsAsset.sha256,
        dictAsset.sha256,
        authorsAsset.sha256,
        ...metaAssets.map((e) => e.sha256),
        ...indexAssets.map((e) => e.sha256),
      };

      statusText.value = '加载标签与词典…';
      final tagsFuture = _fetchOrCacheAsset(cacheDir, tagsAsset);
      final dictFuture = _fetchOrCacheAsset(cacheDir, dictAsset);
      final authorsFuture = _fetchOrCacheAsset(cacheDir, authorsAsset);

      var loadedMetaCount = 0;
      final metaBytesList = List<Uint8List?>.filled(metaAssets.length, null);
      var nextMetaIndex = 0;
      const concurrency = 4;
      final workers = List.generate(
        math.min(concurrency, metaAssets.length),
        (_) async {
          while (true) {
            final idx = nextMetaIndex++;
            if (idx >= metaAssets.length) return;
            metaBytesList[idx] =
                await _fetchOrCacheAsset(cacheDir, metaAssets[idx]);
            loadedMetaCount++;
            statusText.value =
                '加载漫画索引分片… ($loadedMetaCount/${metaAssets.length})';
          }
        },
      );

      final results = await Future.wait([
        tagsFuture,
        dictFuture,
        authorsFuture,
        Future.wait(workers),
      ]);

      final tagsBytes = results[0] as Uint8List;
      final dictBytes = results[1] as Uint8List;
      final authorsBytes = results[2] as Uint8List;

      statusText.value = '解析本地索引…';
      final tagsJson = Map<String, dynamic>.from(
        jsonDecode(utf8.decode(tagsBytes)) as Map,
      );
      final parsedTags = ((tagsJson['tags'] as List?) ?? const [])
          .map((e) => ZmhSearchTag.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      final parsedAuthors = parseAuthorsDict(authorsBytes);
      final parsedDict = parseNgramDict(dictBytes);
      final parsedMetaShards = metaBytesList
          .map((bytes) => parseMetaShard(bytes!))
          .toList();

      final builtState = ZmhSearchIndexState.build(
        totalCount: totalCount,
        metaShardDocs: metaShardDocs,
        tags: parsedTags,
        authorsDict: parsedAuthors,
        ngramDict: parsedDict,
        metaShards: parsedMetaShards,
        indexShards: indexAssets,
      );

      _state = builtState;
      tags.assignAll(parsedTags);
      isReady.value = true;
      statusText.value = '已加载 $totalCount 部漫画索引';

      unawaited(_pruneStaleCacheFiles(cacheDir, validHashes));
    } catch (e, st) {
      Log.e('加载 zmh 搜索索引失败: $e', st);
      errorMessage.value = e.toString();
      statusText.value = '索引加载失败';
      rethrow;
    } finally {
      isLoading.value = false;
    }
  }

  Future<Directory> _getCacheDir() async {
    if (_cacheDir != null) return _cacheDir!;
    final dir = await getApplicationSupportDirectory();
    final cacheDir = Directory(p.join(dir.path, 'zmh_search_cache'));
    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }
    _cacheDir = cacheDir;
    return cacheDir;
  }

  Future<Uint8List> _fetchOrCacheAsset(
    Directory cacheDir,
    ZmhManifestAsset asset,
  ) async {
    final file = File(p.join(cacheDir.path, '${asset.sha256}.bin'));
    if (await file.exists()) {
      return await file.readAsBytes();
    }

    final urlPath = asset.path.startsWith('/') ? asset.path : '/${asset.path}';
    final response = await _dio.get<List<int>>(
      urlPath,
      options: Options(responseType: ResponseType.bytes),
    );
    var bytes = Uint8List.fromList(response.data ?? const []);
    bytes = maybeGunzip(bytes);
    try {
      await file.writeAsBytes(bytes, flush: true);
    } catch (e) {
      Log.logPrint(e);
    }
    return bytes;
  }

  Future<void> _pruneStaleCacheFiles(
    Directory cacheDir,
    Set<String> validHashes,
  ) async {
    try {
      await for (final entity in cacheDir.list()) {
        if (entity is! File) continue;
        final name = p.basename(entity.path);
        if (!name.endsWith('.bin')) continue;
        final hash = name.substring(0, name.length - 4);
        if (!validHashes.contains(hash)) {
          await entity.delete();
        }
      }
    } catch (e) {
      Log.logPrint(e);
    }
  }

  Future<Uint8List> _loadIndexShard(
    ZmhSearchIndexState state,
    int shardId,
  ) async {
    final cached = state.indexCache[shardId];
    if (cached != null) return cached;
    final inflight = state._indexInflight[shardId];
    if (inflight != null) return inflight;

    final future = () async {
      if (shardId < 0 || shardId >= state.indexShards.length) {
        throw RangeError('索引分片不存在: $shardId');
      }
      final cacheDir = await _getCacheDir();
      final bytes =
          await _fetchOrCacheAsset(cacheDir, state.indexShards[shardId]);
      state.indexCache[shardId] = bytes;
      return bytes;
    }();
    state._indexInflight[shardId] = future;
    try {
      return await future;
    } finally {
      state._indexInflight.remove(shardId);
    }
  }

  Future<void> _ensureIndexShardsForDictIndices(
    ZmhSearchIndexState state,
    Iterable<int> dictIndices,
  ) async {
    final neededShards = <int>{};
    for (final idx in dictIndices) {
      final shardId = state.dict.shardIds[idx];
      if (!state.indexCache.containsKey(shardId)) {
        neededShards.add(shardId);
      }
    }
    if (neededShards.isEmpty) return;
    statusText.value = '下载词条检索分片…';
    await Future.wait(
      neededShards.map((shardId) => _loadIndexShard(state, shardId)),
    );
    statusText.value = '已加载 ${state.totalCount} 部漫画索引';
  }

  /// 执行离线全量检索
  Future<List<SearchComicItem>> search({
    required String keyword,
    Set<int> selectedTagBits = const {},
    int page = 1,
    int pageSize = 20,
    String sort = 'relevance',
  }) async {
    await ensureLoaded();
    final state = _state;
    if (state == null) return const [];

    final parsedQuery = parseQuery(keyword);
    final allTerms = [...parsedQuery.include, ...parsedQuery.exclude];
    final dictIndicesToLoad = collectDictIndicesForTerms(state.dict, allTerms);
    if (dictIndicesToLoad.isNotEmpty) {
      await _ensureIndexShardsForDictIndices(state, dictIndicesToLoad);
    }
    return searchInState(
      state,
      keyword: keyword,
      selectedTagBits: selectedTagBits,
      page: page,
      pageSize: pageSize,
      sort: sort,
    );
  }

  // ======================== Pure / Testable Logic ========================

  static Uint8List maybeGunzip(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0x1F &&
        bytes[1] == 0x8B &&
        bytes[2] == 0x08) {
      return Uint8List.fromList(gzip.decode(bytes));
    }
    return bytes;
  }

  static int _align4(int pos) => (pos + 3) & ~3;

  static Uint8List _ensureAlignedRoot(Uint8List bytes) {
    if (bytes.offsetInBytes % 4 == 0) return bytes;
    return Uint8List.fromList(bytes);
  }

  static _PooledStrings _readPooledStrings(
    Uint8List root,
    int pos,
    int count,
  ) {
    final offsets = Uint32List.view(
      root.buffer,
      root.offsetInBytes + pos,
      count + 1,
    );
    pos += (count + 1) * 4;
    final poolLen = offsets[count];
    final pool = Uint8List.sublistView(root, pos, pos + poolLen);
    pos += poolLen;
    pos = _align4(pos);
    return _PooledStrings(offsets: offsets, pool: pool, nextOffset: pos);
  }

  static ZmhMetaShard parseMetaShard(Uint8List rawBytes) {
    final root = _ensureAlignedRoot(rawBytes);
    if (root.length < 20) {
      throw FormatException('meta 文件过小');
    }
    if (root[0] != 90 || root[1] != 77 || root[2] != 72 || root[3] != 109) {
      throw FormatException('meta magic 不匹配');
    }
    final view = ByteData.sublistView(root);
    final version = view.getUint16(4, Endian.little);
    if (version != 5) {
      throw FormatException('meta version 不支持：$version');
    }
    final sepCode = view.getUint16(6, Endian.little);
    final count = view.getUint32(8, Endian.little);
    final tagWordCount = view.getUint32(12, Endian.little);
    final coverBaseCount = view.getUint32(16, Endian.little);

    var pos = 20;
    final ids = Int32List(count);
    var runningId = 0;
    for (var i = 0; i < count; i++) {
      var shift = 0;
      var delta = 0;
      while (true) {
        if (pos >= root.length) {
          throw FormatException('meta ids 编码损坏');
        }
        final b = root[pos++];
        delta |= (b & 0x7F) << shift;
        if ((b & 0x80) == 0) break;
        shift += 7;
        if (shift > 28) {
          throw FormatException('meta ids varint 过长');
        }
      }
      runningId += delta;
      ids[i] = runningId;
    }
    pos = _align4(pos);

    final tagBits = Uint32List.view(
      root.buffer,
      root.offsetInBytes + pos,
      count * tagWordCount,
    );
    pos += count * tagWordCount * 4;

    final flags = Uint8List.sublistView(root, pos, pos + count);
    pos = _align4(pos + count);

    final titles = _readPooledStrings(root, pos, count);
    pos = titles.nextOffset;

    final coverBase = _readPooledStrings(root, pos, coverBaseCount);
    pos = coverBase.nextOffset;

    final Uint16List coverBaseIds;
    if (coverBaseCount <= 255) {
      coverBaseIds = Uint16List(count);
      for (var i = 0; i < count; i++) {
        coverBaseIds[i] = root[pos + i];
      }
      pos = _align4(pos + count);
    } else {
      coverBaseIds = Uint16List.view(
        root.buffer,
        root.offsetInBytes + pos,
        count,
      );
      pos = _align4(pos + count * 2);
    }

    final coverPaths = _readPooledStrings(root, pos, count);
    pos = coverPaths.nextOffset;

    final authorIdsOffsets = Uint32List.view(
      root.buffer,
      root.offsetInBytes + pos,
      count + 1,
    );
    pos += (count + 1) * 4;
    final authorByteLen = authorIdsOffsets[count];
    if ((authorByteLen & 1) != 0) {
      throw FormatException('meta authors 字节长度非法');
    }
    final authorIdsPool = Uint16List.view(
      root.buffer,
      root.offsetInBytes + pos,
      authorByteLen >> 1,
    );
    pos = _align4(pos + authorByteLen);

    final aliases = _readPooledStrings(root, pos, count);

    return ZmhMetaShard(
      count: count,
      sep: sepCode == 0 ? ' ' : String.fromCharCode(sepCode),
      ids: ids,
      tagWordCount: tagWordCount,
      tagBits: tagBits,
      flags: flags,
      titlesOffsets: titles.offsets,
      titlesPool: titles.pool,
      coverBaseOffsets: coverBase.offsets,
      coverBasePool: coverBase.pool,
      coverBaseIds: coverBaseIds,
      coverPathsOffsets: coverPaths.offsets,
      coverPathsPool: coverPaths.pool,
      authorIdsOffsets: authorIdsOffsets,
      authorIdsPool: authorIdsPool,
      aliasesOffsets: aliases.offsets,
      aliasesPool: aliases.pool,
    );
  }

  static ZmhAuthorsDict parseAuthorsDict(Uint8List rawBytes) {
    final root = _ensureAlignedRoot(rawBytes);
    if (root.length < 16) {
      throw FormatException('authors.dict 文件过小');
    }
    if (root[0] != 90 || root[1] != 77 || root[2] != 72 || root[3] != 97) {
      throw FormatException('authors.dict magic 不匹配');
    }
    final view = ByteData.sublistView(root);
    final version = view.getUint16(4, Endian.little);
    if (version != 1) {
      throw FormatException('authors.dict version 不支持：$version');
    }
    final count = view.getUint32(8, Endian.little);
    var pos = 16;
    final ids = Uint16List.view(root.buffer, root.offsetInBytes + pos, count);
    pos = _align4(pos + count * 2);

    final namesOffsets = Uint32List.view(
      root.buffer,
      root.offsetInBytes + pos,
      count + 1,
    );
    pos += (count + 1) * 4;
    final poolLen = namesOffsets[count];
    final namesPool = Uint8List.sublistView(root, pos, pos + poolLen);

    return ZmhAuthorsDict(
      count: count,
      ids: ids,
      namesOffsets: namesOffsets,
      namesPool: namesPool,
    );
  }

  static ZmhNgramDict parseNgramDict(Uint8List rawBytes) {
    final root = _ensureAlignedRoot(rawBytes);
    if (root.length < 16) {
      throw FormatException('dict 文件过小');
    }
    if (root[0] != 90 || root[1] != 77 || root[2] != 72 || root[3] != 100) {
      throw FormatException('dict magic 不匹配');
    }
    final view = ByteData.sublistView(root);
    final version = view.getUint16(4, Endian.little);
    final n = view.getUint16(6, Endian.little);
    final count = view.getUint32(8, Endian.little);
    var pos = 16;

    final keys = Uint32List.view(root.buffer, root.offsetInBytes + pos, count);
    pos += count * 4;

    if (version == 2) {
      final shardIds =
          Uint32List.view(root.buffer, root.offsetInBytes + pos, count);
      pos += count * 4;
      final offsets =
          Uint32List.view(root.buffer, root.offsetInBytes + pos, count);
      pos += count * 4;
      final lengths =
          Uint32List.view(root.buffer, root.offsetInBytes + pos, count);
      pos += count * 4;
      final dfs =
          Uint32List.view(root.buffer, root.offsetInBytes + pos, count);
      return ZmhNgramDict(
        version: version,
        n: n,
        count: count,
        keys: keys,
        shardIds: shardIds,
        offsets: offsets,
        lengths: lengths,
        dfs: dfs,
      );
    }

    if (version == 3) {
      final shardIds = Uint8List.sublistView(root, pos, pos + count);
      pos = _align4(pos + count);
      final offsets =
          Uint32List.view(root.buffer, root.offsetInBytes + pos, count);
      pos += count * 4;
      final lengths =
          Uint16List.view(root.buffer, root.offsetInBytes + pos, count);
      pos += count * 2;
      final dfs = Uint16List.view(root.buffer, root.offsetInBytes + pos, count);
      return ZmhNgramDict(
        version: version,
        n: n,
        count: count,
        keys: keys,
        shardIds: shardIds,
        offsets: offsets,
        lengths: lengths,
        dfs: dfs,
      );
    }

    throw FormatException('dict version 不支持：$version');
  }

  static String decodeSlice(Uint8List pool, Uint32List offsets, int index) {
    final start = offsets[index];
    final end = offsets[index + 1];
    if (end <= start) return '';
    return utf8.decode(Uint8List.sublistView(pool, start, end));
  }

  static String normalizeQuery(String input) {
    if (input.isEmpty) return '';
    final sb = StringBuffer();
    for (final rune in input.runes) {
      if (rune == 0x3000) {
        sb.writeCharCode(0x20);
      } else if (rune >= 0xFF01 && rune <= 0xFF5E) {
        sb.writeCharCode(rune - 0xFEE0);
      } else {
        sb.writeCharCode(rune);
      }
    }
    return sb
        .toString()
        .toLowerCase()
        .replaceAll(_nonWordRegExp, '');
  }

  static ({List<String> include, List<String> exclude, List<String> shortInclude})
      parseQuery(String raw) {
    final tokens = raw
        .trim()
        .split(_wsRegExp)
        .where((e) => e.isNotEmpty)
        .toList();
    final include = <String>{};
    final exclude = <String>{};
    final shortInclude = <String>{};
    for (final token in tokens) {
      final isExclude =
          (token.startsWith('-') || token.startsWith('－')) && token.length > 1;
      final body = isExclude ? token.substring(1) : token;
      final norm = normalizeQuery(body);
      if (norm.isEmpty) continue;
      if (norm.length < 2) {
        if (!isExclude) {
          shortInclude.add(norm);
        }
        continue;
      }
      if (isExclude) {
        exclude.add(norm);
      } else {
        include.add(norm);
      }
    }
    final sortedExclude = exclude.toList()..sort();
    final sortedInclude =
        include.where((e) => !exclude.contains(e)).toList()..sort();
    return (
      include: sortedInclude,
      exclude: sortedExclude,
      shortInclude: shortInclude.toList()..sort(),
    );
  }

  static List<String> buildNgrams(String term, int n) {
    if (term.length < n) return const [];
    final grams = <String>{};
    for (var i = 0; i <= term.length - n; i++) {
      grams.add(term.substring(i, i + n));
    }
    return grams.toList();
  }

  static int? encodeTwoGram(String gram) {
    if (gram.length != 2) return null;
    return (gram.codeUnitAt(0) << 16) | gram.codeUnitAt(1);
  }

  static int binarySearchKey(Uint32List keys, int target) {
    var low = 0;
    var high = keys.length - 1;
    while (low <= high) {
      final mid = (low + high) >> 1;
      final val = keys[mid];
      if (val == target) return mid;
      if (val < target) {
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }
    return -1;
  }

  static List<int> collectDictIndicesForTerms(
    ZmhNgramDict dict,
    List<String> terms,
  ) {
    final indices = <int>{};
    for (final term in terms) {
      for (final gram in buildNgrams(term, dict.n)) {
        final key = encodeTwoGram(gram);
        if (key == null) continue;
        final idx = binarySearchKey(dict.keys, key);
        if (idx >= 0) {
          indices.add(idx);
        }
      }
    }
    return indices.toList();
  }

  static void _forEachPostingDoc(
    ZmhSearchIndexState state,
    int dictIndex,
    void Function(int doc) onDoc,
  ) {
    final shardId = state.dict.shardIds[dictIndex];
    final shardBytes = state.indexCache[shardId];
    if (shardBytes == null) {
      throw StateError('索引分片尚未加载: $shardId');
    }
    final offset = state.dict.offsets[dictIndex];
    final length = state.dict.lengths[dictIndex];
    var pos = offset;
    final end = offset + length;
    var docId = -1;
    while (pos < end) {
      var shift = 0;
      var delta = 0;
      while (true) {
        final b = shardBytes[pos++];
        delta |= (b & 0x7F) << shift;
        if ((b & 0x80) == 0) break;
        shift += 7;
      }
      docId += delta;
      onDoc(docId);
    }
  }

  static List<_TagMask> _compileTagMasks(Iterable<int> bits) {
    final grouped = <int, int>{};
    for (final bit in bits) {
      if (bit < 0) continue;
      final word = bit >> 5;
      grouped[word] = (grouped[word] ?? 0) | (1 << (bit & 31));
    }
    final entries = grouped.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return entries.map((e) => _TagMask(e.key, e.value)).toList();
  }

  static bool _matchesTagMasks(
    ZmhSearchIndexState state,
    int doc,
    List<_TagMask> requiredMasks,
  ) {
    if (requiredMasks.isEmpty) return true;
    final words = state.metaTagWordCount;
    for (final tm in requiredMasks) {
      if (tm.wordIndex < 0 || tm.wordIndex >= words) return false;
      final word = state.metaTagBits[doc * words + tm.wordIndex];
      if ((word & tm.mask) != tm.mask) return false;
    }
    return true;
  }

  static List<String> _decodeAuthors(
    ZmhMetaShard shard,
    int localDoc,
    Map<int, String> authorNameById,
  ) {
    final startByte = shard.authorIdsOffsets[localDoc];
    final endByte = shard.authorIdsOffsets[localDoc + 1];
    if (endByte <= startByte || (startByte & 1) != 0 || (endByte & 1) != 0) {
      return const [];
    }
    final startIdx = startByte >> 1;
    final endIdx = endByte >> 1;
    final authors = <String>[];
    for (var i = startIdx; i < endIdx; i++) {
      final name = authorNameById[shard.authorIdsPool[i]];
      if (name != null && name.isNotEmpty) {
        authors.add(name);
      }
    }
    return authors;
  }

  static List<ZmhSearchTag> _decodeTags(ZmhSearchIndexState state, int doc) {
    final result = <ZmhSearchTag>[];
    final base = doc * state.metaTagWordCount;
    for (var bit = 0; bit < state.tagByBit.length; bit++) {
      final wordIndex = bit >> 5;
      if (wordIndex >= state.metaTagWordCount) break;
      final word = state.metaTagBits[base + wordIndex];
      if (((word >> (bit & 31)) & 1) == 1) {
        final tag = state.tagByBit[bit];
        if (tag != null) result.add(tag);
      }
    }
    return result;
  }

  static SearchComicItem buildSearchItem(ZmhSearchIndexState state, int doc) {
    final flag = state.metaFlags[doc];
    final isHidden = (flag & 1) != 0;
    final isHideChapter = (flag & 2) != 0;
    final needLogin = (flag & 4) != 0;
    final isLocked = (flag & 8) != 0;

    final shardIdx = state._shardIndex(doc);
    final shard = state.metaShards[shardIdx];
    final local = state._localIndex(doc, shardIdx);

    final title = decodeSlice(shard.titlesPool, shard.titlesOffsets, local);
    final coverPath =
        decodeSlice(shard.coverPathsPool, shard.coverPathsOffsets, local);
    final baseId = shard.coverBaseIds[local];
    final coverBase = baseId == 0
        ? ''
        : decodeSlice(shard.coverBasePool, shard.coverBaseOffsets, baseId);
    final cover = coverBase.isNotEmpty ? '$coverBase$coverPath' : coverPath;
    final authors = _decodeAuthors(shard, local, state.authorNameById);
    final comicTags = _decodeTags(state, doc);

    return SearchComicItem(
      comicId: state.metaIds[doc],
      title: title,
      cover: cover,
      author: authors.join(' / '),
      lastChapterName: 'ID: ${state.metaIds[doc]}',
      tags: comicTags.map((e) => e.name).join(' / '),
      needLogin: needLogin,
      isHidden: isHidden,
      isLocked: isLocked,
      isHideChapter: isHideChapter,
    );
  }

  static Uint8List _buildExcludeMask(
    ZmhSearchIndexState state,
    List<String> excludeTerms,
  ) {
    final mask = Uint8List(state.totalCount);
    final touched = <int>[];
    for (final term in excludeTerms) {
      final grams = buildNgrams(term, state.dict.n);
      if (grams.isEmpty) continue;
      final dictIndices = <int>[];
      for (final g in grams) {
        final key = encodeTwoGram(g);
        if (key == null) continue;
        final idx = binarySearchKey(state.dict.keys, key);
        if (idx >= 0) dictIndices.add(idx);
      }
      if (dictIndices.isEmpty) continue;
      dictIndices.sort((a, b) => state.dict.dfs[a].compareTo(state.dict.dfs[b]));
      final threshold = math.min(
        math.max(1, (grams.length * 0.6).ceil()),
        dictIndices.length,
      );
      for (final idx in dictIndices) {
        _forEachPostingDoc(state, idx, (doc) {
          if (mask[doc] == 1) return;
          final c = state._counts[doc];
          if (c == 0) touched.add(doc);
          state._counts[doc] = c + 1;
        });
      }
      for (final doc in touched) {
        if (state._counts[doc] >= threshold) {
          mask[doc] = 1;
        }
        state._counts[doc] = 0;
      }
      touched.clear();
    }
    return mask;
  }

  static void _resetTouched(ZmhSearchIndexState state) {
    for (final doc in state._touched) {
      state._counts[doc] = 0;
      state._scores[doc] = 0;
    }
    state._touched.clear();
  }

  static List<SearchComicItem> searchInState(
    ZmhSearchIndexState state, {
    required String keyword,
    Set<int> selectedTagBits = const {},
    int page = 1,
    int pageSize = 20,
    String sort = 'relevance',
  }) {
    final parsed = parseQuery(keyword);
    final include = parsed.include;
    final exclude = parsed.exclude;
    final shortInclude = parsed.shortInclude;

    final sortedTagBits = selectedTagBits.toList()..sort();
    final requiredMasks = _compileTagMasks(sortedTagBits);
    final cacheKey =
        '$sort|${sortedTagBits.join(",")}|${include.join(" ")}|-${exclude.join(" ")}|${shortInclude.join(" ")}';

    final safeSize = pageSize.clamp(1, 100);
    final safePage = math.max(1, page);
    final start = (safePage - 1) * safeSize;

    if (state._cachedQueryKey == cacheKey && state._cachedDocIds != null) {
      final docs = state._cachedDocIds!;
      if (start >= docs.length) return const [];
      final end = math.min(docs.length, start + safeSize);
      return [
        for (var i = start; i < end; i++) buildSearchItem(state, docs[i]),
      ];
    }

    final totalDocs = state.totalCount;
    final excludeMask =
        exclude.isNotEmpty ? _buildExcludeMask(state, exclude) : null;

    // 1. 仅标签筛选或仅单字短词检索
    if (include.isEmpty) {
      if (requiredMasks.isEmpty && exclude.isEmpty && shortInclude.isEmpty) {
        state._cachedQueryKey = cacheKey;
        state._cachedDocIds = Int32List(0);
        return const [];
      }

      final matched = <int>[];
      if (sort == 'id_asc') {
        for (var doc = 0; doc < totalDocs; doc++) {
          if (excludeMask != null && excludeMask[doc] == 1) continue;
          if (!_matchesTagMasks(state, doc, requiredMasks)) continue;
          if (shortInclude.isNotEmpty &&
              !_matchesAllTermsInMetadata(state, doc, shortInclude)) {
            continue;
          }
          matched.add(doc);
        }
      } else {
        for (var doc = totalDocs - 1; doc >= 0; doc--) {
          if (excludeMask != null && excludeMask[doc] == 1) continue;
          if (!_matchesTagMasks(state, doc, requiredMasks)) continue;
          if (shortInclude.isNotEmpty &&
              !_matchesAllTermsInMetadata(state, doc, shortInclude)) {
            continue;
          }
          matched.add(doc);
        }
      }
      final docIds = Int32List.fromList(matched);
      state._cachedQueryKey = cacheKey;
      state._cachedDocIds = docIds;
      if (start >= docIds.length) return const [];
      final end = math.min(docIds.length, start + safeSize);
      return [
        for (var i = start; i < end; i++) buildSearchItem(state, docIds[i]),
      ];
    }

    // 2. 多词检索
    if (include.length > 1) {
      final candidates = <int>[];
      final localTouched = <int>[];
      for (final term in include) {
        final grams = buildNgrams(term, state.dict.n);
        if (grams.isEmpty) continue;
        final dictIndices = <int>[];
        for (final g in grams) {
          final key = encodeTwoGram(g);
          if (key == null) continue;
          final idx = binarySearchKey(state.dict.keys, key);
          if (idx >= 0) dictIndices.add(idx);
        }
        if (dictIndices.isEmpty) continue;
        dictIndices.sort((a, b) => state.dict.dfs[a].compareTo(state.dict.dfs[b]));
        final threshold = math.min(
          math.max(1, (grams.length * 0.6).ceil()),
          dictIndices.length,
        );
        for (final idx in dictIndices) {
          _forEachPostingDoc(state, idx, (doc) {
            if (excludeMask != null && excludeMask[doc] == 1) return;
            if (!_matchesTagMasks(state, doc, requiredMasks)) return;
            final c = state._counts[doc];
            if (c == 0) localTouched.add(doc);
            state._counts[doc] = c + 1;
          });
        }
        for (final doc in localTouched) {
          final c = state._counts[doc];
          if (c >= threshold) {
            final prev = state._scores[doc];
            if (prev == 0) candidates.add(doc);
            state._scores[doc] =
                sort == 'relevance' ? (prev + c / grams.length) : 1.0;
          }
          state._counts[doc] = 0;
        }
        localTouched.clear();
      }

      if (shortInclude.isNotEmpty) {
        candidates.retainWhere(
          (doc) => _matchesAllTermsInMetadata(state, doc, shortInclude),
        );
      }

      if (candidates.isEmpty) {
        for (final doc in candidates) {
          state._scores[doc] = 0;
        }
        state._cachedQueryKey = cacheKey;
        state._cachedDocIds = Int32List(0);
        return const [];
      }

      if (sort == 'relevance') {
        for (final doc in candidates) {
          final shardIdx = state._shardIndex(doc);
          final shard = state.metaShards[shardIdx];
          final local = state._localIndex(doc, shardIdx);
          final titleNorm = normalizeQuery(
            decodeSlice(shard.titlesPool, shard.titlesOffsets, local),
          );
          final aliasNorm = normalizeQuery(
            decodeSlice(shard.aliasesPool, shard.aliasesOffsets, local),
          );
          final authorsNorm = normalizeQuery(
            _decodeAuthors(shard, local, state.authorNameById)
                .join(state.metaSep),
          );
          var score = state._scores[doc];
          for (final term in include) {
            if (titleNorm.contains(term)) score += 1.4;
            if (aliasNorm.contains(term)) score += 0.6;
            if (authorsNorm.contains(term)) score += 0.4;
          }
          state._scores[doc] = score;
        }
        candidates.sort((a, b) {
          final cmp = state._scores[b].compareTo(state._scores[a]);
          if (cmp != 0) return cmp;
          return state.metaIds[b].compareTo(state.metaIds[a]);
        });
      } else {
        candidates.sort((a, b) => sort == 'id_asc' ? a.compareTo(b) : b.compareTo(a));
      }

      final docIds = Int32List.fromList(candidates);
      for (final doc in candidates) {
        state._scores[doc] = 0;
      }
      state._cachedQueryKey = cacheKey;
      state._cachedDocIds = docIds;
      if (start >= docIds.length) return const [];
      final end = math.min(docIds.length, start + safeSize);
      return [
        for (var i = start; i < end; i++) buildSearchItem(state, docIds[i]),
      ];
    }

    // 3. 单词检索
    final term = include.first;
    final grams = buildNgrams(term, state.dict.n);
    final dictIndices = <int>[];
    for (final g in grams) {
      final key = encodeTwoGram(g);
      if (key == null) continue;
      final idx = binarySearchKey(state.dict.keys, key);
      if (idx >= 0) dictIndices.add(idx);
    }
    if (dictIndices.isEmpty) {
      state._cachedQueryKey = cacheKey;
      state._cachedDocIds = Int32List(0);
      return const [];
    }

    dictIndices.sort((a, b) => state.dict.dfs[a].compareTo(state.dict.dfs[b]));
    final threshold = math.min(
      math.max(1, (grams.length * 0.6).ceil()),
      dictIndices.length,
    );

    for (final idx in dictIndices) {
      _forEachPostingDoc(state, idx, (doc) {
        if (excludeMask != null && excludeMask[doc] == 1) return;
        if (!_matchesTagMasks(state, doc, requiredMasks)) return;
        final c = state._counts[doc];
        if (c == 0) state._touched.add(doc);
        state._counts[doc] = c + 1;
      });
    }

    if (sort == 'id_desc' || sort == 'id_asc') {
      final matched = <int>[];
      if (sort == 'id_asc') {
        for (var doc = 0; doc < totalDocs; doc++) {
          if (state._counts[doc] >= threshold &&
              (shortInclude.isEmpty ||
                  _matchesAllTermsInMetadata(state, doc, shortInclude))) {
            matched.add(doc);
          }
        }
      } else {
        for (var doc = totalDocs - 1; doc >= 0; doc--) {
          if (state._counts[doc] >= threshold &&
              (shortInclude.isEmpty ||
                  _matchesAllTermsInMetadata(state, doc, shortInclude))) {
            matched.add(doc);
          }
        }
      }
      _resetTouched(state);
      final docIds = Int32List.fromList(matched);
      state._cachedQueryKey = cacheKey;
      state._cachedDocIds = docIds;
      if (start >= docIds.length) return const [];
      final end = math.min(docIds.length, start + safeSize);
      return [
        for (var i = start; i < end; i++) buildSearchItem(state, docIds[i]),
      ];
    }

    final ranked = <int>[];
    for (final doc in state._touched) {
      final count = state._counts[doc];
      if (count < threshold) continue;
      if (shortInclude.isNotEmpty &&
          !_matchesAllTermsInMetadata(state, doc, shortInclude)) {
        continue;
      }
      var score = count / grams.length;
      final shardIdx = state._shardIndex(doc);
      final shard = state.metaShards[shardIdx];
      final local = state._localIndex(doc, shardIdx);
      final titleNorm = normalizeQuery(
        decodeSlice(shard.titlesPool, shard.titlesOffsets, local),
      );
      if (titleNorm.contains(term)) score += 1.4;
      final aliasNorm = normalizeQuery(
        decodeSlice(shard.aliasesPool, shard.aliasesOffsets, local),
      );
      if (aliasNorm.contains(term)) score += 0.6;
      final authorsNorm = normalizeQuery(
        _decodeAuthors(shard, local, state.authorNameById).join(state.metaSep),
      );
      if (authorsNorm.contains(term)) score += 0.4;
      state._scores[doc] = score;
      ranked.add(doc);
    }

    ranked.sort((a, b) {
      final cmp = state._scores[b].compareTo(state._scores[a]);
      if (cmp != 0) return cmp;
      return state.metaIds[b].compareTo(state.metaIds[a]);
    });

    _resetTouched(state);
    final docIds = Int32List.fromList(ranked);
    state._cachedQueryKey = cacheKey;
    state._cachedDocIds = docIds;
    if (start >= docIds.length) return const [];
    final end = math.min(docIds.length, start + safeSize);
    return [
      for (var i = start; i < end; i++) buildSearchItem(state, docIds[i]),
    ];
  }

  static bool _matchesAllTermsInMetadata(
    ZmhSearchIndexState state,
    int doc,
    List<String> terms,
  ) {
    final shardIdx = state._shardIndex(doc);
    final shard = state.metaShards[shardIdx];
    final local = state._localIndex(doc, shardIdx);
    final titleNorm = normalizeQuery(
      decodeSlice(shard.titlesPool, shard.titlesOffsets, local),
    );
    final aliasNorm = normalizeQuery(
      decodeSlice(shard.aliasesPool, shard.aliasesOffsets, local),
    );
    final authorsNorm = normalizeQuery(
      _decodeAuthors(shard, local, state.authorNameById).join(state.metaSep),
    );
    for (final term in terms) {
      if (!titleNorm.contains(term) &&
          !aliasNorm.contains(term) &&
          !authorsNorm.contains(term)) {
        return false;
      }
    }
    return true;
  }
}
