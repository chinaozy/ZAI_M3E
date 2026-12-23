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

class ZmhMetaCore {
  final int count;
  final int tagWordCount;
  final Int32List ids;
  final Uint32List tagBits;
  final Uint8List flags;

  const ZmhMetaCore({
    required this.count,
    required this.tagWordCount,
    required this.ids,
    required this.tagBits,
    required this.flags,
  });
}

class ZmhMetaText {
  final int count;
  final String sep;
  final Uint32List titlesOffsets;
  final Uint8List titlesPool;
  final Uint32List aliasesOffsets;
  final Uint8List aliasesPool;
  /// Element indices into [authorIdsPool] (NOT byte offsets).
  final Uint32List authorIdsOffsets;
  final Uint32List authorIdsPool;

  const ZmhMetaText({
    required this.count,
    required this.sep,
    required this.titlesOffsets,
    required this.titlesPool,
    required this.aliasesOffsets,
    required this.aliasesPool,
    required this.authorIdsOffsets,
    required this.authorIdsPool,
  });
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
  /// Byte offsets into [authorIdsPool] (each author ID is uint16).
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
  final List<int> ids;
  final Uint32List namesOffsets;
  final Uint8List namesPool;
  final bool nulTerminated;

  const ZmhAuthorsDict({
    required this.count,
    required this.ids,
    required this.namesOffsets,
    required this.namesPool,
    this.nulTerminated = false,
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

class ZmhIndexShard {
  final int n;
  final int shardId;
  final int shardCount;
  final Uint32List singleKeys;
  final Uint32List singleDocs;
  final Uint32List multiKeys;
  final Uint32List multiOffsets;
  final Uint32List multiLengths;
  final Uint8List postings;

  const ZmhIndexShard({
    required this.n,
    required this.shardId,
    required this.shardCount,
    required this.singleKeys,
    required this.singleDocs,
    required this.multiKeys,
    required this.multiOffsets,
    required this.multiLengths,
    required this.postings,
  });
}

class ZmhDeltaDoc {
  int comicId;
  int flags;
  Uint32List tagWords;
  String title;
  String cover;
  String aliasesText;
  List<int> authorIds;

  ZmhDeltaDoc({
    required this.comicId,
    required this.flags,
    required this.tagWords,
    required this.title,
    required this.cover,
    required this.aliasesText,
    required this.authorIds,
  });

  ZmhDeltaDoc clone() => ZmhDeltaDoc(
        comicId: comicId,
        flags: flags,
        tagWords: Uint32List.fromList(tagWords),
        title: title,
        cover: cover,
        aliasesText: aliasesText,
        authorIds: List<int>.from(authorIds),
      );
}

class ZmhDelta {
  final String sep;
  final int tagWordCount;
  final List<({int id, String name})> newAuthors;
  final List<int> deletedIds;
  final List<({int comicId, int flags})> flagsPatches;
  final List<({int comicId, Uint32List tagWords})> tagPatches;
  final List<({int comicId, String cover})> coverPatches;
  final List<ZmhDeltaDoc> upserts;

  const ZmhDelta({
    required this.sep,
    required this.tagWordCount,
    required this.newAuthors,
    required this.deletedIds,
    required this.flagsPatches,
    required this.tagPatches,
    required this.coverPatches,
    required this.upserts,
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

class _AuthorSearchIndex {
  final Uint32List authorIdsBySlot;
  final List<String> authorNormNames;
  final Uint32List authorDocOffsets;
  final Int32List authorDocIds;
  final Map<int, List<int>> authorNgramMap;

  const _AuthorSearchIndex({
    required this.authorIdsBySlot,
    required this.authorNormNames,
    required this.authorDocOffsets,
    required this.authorDocIds,
    required this.authorNgramMap,
  });
}

class _PostingSource {
  final int singleDocId;
  final Uint8List? postings;
  final int offset;
  final int length;
  final List<int>? deltaDocs;
  final List<int>? authorSlots;
  final int estDf;

  const _PostingSource({
    required this.singleDocId,
    required this.postings,
    required this.offset,
    required this.length,
    required this.deltaDocs,
    required this.authorSlots,
    required this.estDf,
  });
}

class ZmhSearchIndexState {
  final int baseCount;
  final int slotCount;
  final int activeCount;
  final int ngramN;
  final String metaSep;
  final String metaFormat;
  final int metaShardDocs;
  final int? metaShardShift;
  final int metaShardMask;
  final List<ZmhMetaShard> metaShards;

  final ZmhManifestAsset? metaTextAsset;
  ZmhMetaText? metaText;
  final ZmhManifestAsset? authorsAsset;
  ZmhAuthorsDict? authorsDict;
  Future<void>? _textAndAuthorsInflight;

  final int coverShardDocs;
  final int? coverShardShift;
  final int coverShardMask;
  final List<ZmhManifestAsset> metaCoverAssets;
  final Map<int, List<String>> metaCoverCache;
  final Map<int, Future<List<String>>> _metaCoverInflight = {};

  final Int32List metaIds;
  final int metaTagWordCount;
  final Uint32List metaTagBits;
  final Uint8List metaFlags;
  final Uint8List? overriddenBase;
  final Map<int, String>? coverOverrides;
  final List<ZmhDeltaDoc> deltaDocs;
  final Map<int, List<int>> deltaPostings;

  final List<ZmhSearchTag> tags;
  final List<ZmhSearchTag?> tagByBit;
  final Map<int, String> authorOverrides;
  final Map<int, String> authorNameCache;

  final ZmhNgramDict? dict;
  final List<ZmhManifestAsset> indexShards;
  final Map<int, Uint8List> indexCache;
  final Map<int, ZmhIndexShard> shardCache;
  final Map<int, Future<void>> _indexInflight = {};

  _AuthorSearchIndex? _authorSearchIndex;

  final Uint32List _docTokenSeen;
  int _tokenStamp = 0;
  final Uint32List _excludeStamps;
  int _excludeStamp = 0;
  final Uint16List _counts;
  final Float32List _scores;
  final List<int> _touched = [];

  String? _cachedQueryKey;
  Int32List? _cachedDocIds;

  /// Number of searchable active documents (excluding deleted/overridden base docs).
  int get totalCount => activeCount;

  /// Compatibility alias for callers accessing author names directly.
  Map<int, String> get authorNameById => authorNameCache;

  ZmhSearchIndexState({
    required this.baseCount,
    required this.slotCount,
    required this.activeCount,
    required this.ngramN,
    required this.metaSep,
    required this.metaFormat,
    required this.metaShardDocs,
    required this.metaShardShift,
    required this.metaShardMask,
    required this.metaShards,
    this.metaTextAsset,
    this.metaText,
    this.authorsAsset,
    this.authorsDict,
    int? coverShardDocs,
    int? coverShardShift,
    this.coverShardMask = 0,
    List<ZmhManifestAsset>? metaCoverAssets,
    Map<int, List<String>>? metaCoverCache,
    required this.metaIds,
    required this.metaTagWordCount,
    required this.metaTagBits,
    required this.metaFlags,
    this.overriddenBase,
    this.coverOverrides,
    List<ZmhDeltaDoc>? deltaDocs,
    Map<int, List<int>>? deltaPostings,
    required this.tags,
    required this.tagByBit,
    Map<int, String>? authorOverrides,
    Map<int, String>? authorNameCache,
    required this.dict,
    required this.indexShards,
    Map<int, Uint8List>? indexCache,
    Map<int, ZmhIndexShard>? shardCache,
  })  : coverShardDocs = coverShardDocs ?? math.max(1, baseCount),
        coverShardShift = coverShardShift ??
            _computePowerOfTwoShift(coverShardDocs ?? math.max(1, baseCount)),
        metaCoverAssets = metaCoverAssets ?? const [],
        metaCoverCache = metaCoverCache ?? {},
        deltaDocs = deltaDocs ?? const [],
        deltaPostings = deltaPostings ?? const {},
        authorOverrides = authorOverrides ?? {},
        authorNameCache = authorNameCache ?? {},
        indexCache = indexCache ?? {},
        shardCache = shardCache ?? {},
        _docTokenSeen = Uint32List(slotCount),
        _excludeStamps = Uint32List(slotCount),
        _counts = Uint16List(slotCount),
        _scores = Float32List(slotCount);

  static ZmhSearchIndexState build({
    required int totalCount,
    required int metaShardDocs,
    required List<ZmhSearchTag> tags,
    required ZmhAuthorsDict authorsDict,
    required ZmhNgramDict? ngramDict,
    required List<ZmhMetaShard> metaShards,
    required List<ZmhManifestAsset> indexShards,
    ZmhManifestAsset? authorsAsset,
    List<ZmhDelta> deltas = const [],
    int? ngramN,
  }) {
    final tagByBit = _buildTagByBit(tags);
    final authorNameCache = <int, String>{};
    for (var i = 0; i < authorsDict.count; i++) {
      final id = authorsDict.ids[i];
      final name = authorsDict.nulTerminated
          ? ZmhSearchIndexService.decodeNulSlice(
              authorsDict.namesPool,
              authorsDict.namesOffsets,
              i,
            )
          : ZmhSearchIndexService.decodeSlice(
              authorsDict.namesPool,
              authorsDict.namesOffsets,
              i,
            );
      if (name.isNotEmpty) {
        authorNameCache[id] = name;
      }
    }

    final baseIds = Int32List(totalCount);
    final baseFlags = Uint8List(totalCount);
    var tagWordCount = 0;
    var sep = '';
    for (final shard in metaShards) {
      if (sep.isEmpty) sep = shard.sep;
      if (tagWordCount == 0) tagWordCount = shard.tagWordCount;
    }
    final baseTagBits = Uint32List(totalCount * tagWordCount);
    var offset = 0;
    for (final shard in metaShards) {
      baseIds.setRange(offset, offset + shard.count, shard.ids);
      baseFlags.setRange(offset, offset + shard.count, shard.flags);
      if (tagWordCount > 0 && shard.count > 0) {
        baseTagBits.setRange(
          offset * tagWordCount,
          (offset + shard.count) * tagWordCount,
          shard.tagBits,
        );
      }
      offset += shard.count;
    }

    final authorOverrides = <int, String>{};
    final applied = _applyDeltas(
      baseCount: totalCount,
      baseIds: baseIds,
      baseFlags: baseFlags,
      baseTagBits: baseTagBits,
      tagWordCount: tagWordCount,
      deltas: deltas,
      authorOverrides: authorOverrides,
    );

    final effectiveSep = sep.isEmpty ? ' ' : sep;
    final effectiveNgramN = ngramDict?.n ?? math.max(2, ngramN ?? 2);
    final shift = _computePowerOfTwoShift(metaShardDocs);
    final mask = shift == null ? 0 : metaShardDocs - 1;

    final state = ZmhSearchIndexState(
      baseCount: totalCount,
      slotCount: applied.slotCount,
      activeCount: applied.activeCount,
      ngramN: effectiveNgramN,
      metaSep: effectiveSep,
      metaFormat: 'metaLite',
      metaShardDocs: metaShardDocs,
      metaShardShift: shift,
      metaShardMask: mask,
      metaShards: metaShards,
      authorsAsset: authorsAsset,
      authorsDict: authorsDict,
      metaIds: applied.metaIds,
      metaTagWordCount: tagWordCount,
      metaTagBits: applied.metaTagBits,
      metaFlags: applied.metaFlags,
      overriddenBase: applied.overriddenBase,
      coverOverrides: applied.coverOverrides,
      deltaDocs: applied.deltaDocs,
      deltaPostings: const {},
      tags: tags,
      tagByBit: tagByBit,
      authorOverrides: authorOverrides,
      authorNameCache: authorNameCache,
      dict: ngramDict,
      indexShards: indexShards,
    );

    if (applied.deltaDocs.isNotEmpty) {
      state.deltaPostings.addAll(
        _buildDeltaPostings(
          applied.deltaDocs,
          totalCount,
          state,
          effectiveSep,
          effectiveNgramN,
          ngramDict != null,
        ),
      );
    }
    return state;
  }

  static ZmhSearchIndexState buildFromColumnar({
    required ZmhMetaCore metaCore,
    required List<ZmhSearchTag> tags,
    required List<ZmhManifestAsset> indexShards,
    required ZmhManifestAsset metaTextAsset,
    required ZmhManifestAsset authorsAsset,
    required List<ZmhManifestAsset> metaCoverAssets,
    required int coverShardDocs,
    ZmhMetaText? metaText,
    ZmhAuthorsDict? authorsDict,
    ZmhNgramDict? ngramDict,
    List<ZmhDelta> deltas = const [],
    int ngramN = 2,
    Map<int, List<String>>? initialCoverCache,
    Map<int, ZmhIndexShard>? initialShardCache,
    Map<int, Uint8List>? initialIndexCache,
  }) {
    final tagByBit = _buildTagByBit(tags);
    final baseCount = metaCore.count;
    final tagWordCount = metaCore.tagWordCount;
    final baseIds = Int32List.fromList(metaCore.ids);
    final baseFlags = Uint8List.fromList(metaCore.flags);
    final baseTagBits = Uint32List.fromList(metaCore.tagBits);

    final authorOverrides = <int, String>{};
    final applied = _applyDeltas(
      baseCount: baseCount,
      baseIds: baseIds,
      baseFlags: baseFlags,
      baseTagBits: baseTagBits,
      tagWordCount: tagWordCount,
      deltas: deltas,
      authorOverrides: authorOverrides,
    );

    final sep = (metaText != null && metaText.sep.isNotEmpty)
        ? metaText.sep
        : (deltas.isNotEmpty && deltas.last.sep.isNotEmpty
            ? deltas.last.sep
            : ' ');
    final effectiveNgramN = ngramDict?.n ?? math.max(2, ngramN);
    final effectiveCoverShardDocs =
        coverShardDocs > 0 ? coverShardDocs : math.max(1, baseCount);
    final coverShift = _computePowerOfTwoShift(effectiveCoverShardDocs);
    final coverMask = coverShift == null ? 0 : effectiveCoverShardDocs - 1;
    final metaShardDocs = math.max(1, baseCount);
    final metaShift = _computePowerOfTwoShift(metaShardDocs);
    final metaMask = metaShift == null ? 0 : metaShardDocs - 1;

    final deltaPostings = <int, List<int>>{};
    final state = ZmhSearchIndexState(
      baseCount: baseCount,
      slotCount: applied.slotCount,
      activeCount: applied.activeCount,
      ngramN: effectiveNgramN,
      metaSep: sep,
      metaFormat: 'columnar',
      metaShardDocs: metaShardDocs,
      metaShardShift: metaShift,
      metaShardMask: metaMask,
      metaShards: const [],
      metaTextAsset: metaTextAsset,
      metaText: metaText,
      authorsAsset: authorsAsset,
      authorsDict: authorsDict,
      coverShardDocs: effectiveCoverShardDocs,
      coverShardShift: coverShift,
      coverShardMask: coverMask,
      metaCoverAssets: metaCoverAssets,
      metaCoverCache:
          initialCoverCache != null ? Map.of(initialCoverCache) : {},
      metaIds: applied.metaIds,
      metaTagWordCount: tagWordCount,
      metaTagBits: applied.metaTagBits,
      metaFlags: applied.metaFlags,
      overriddenBase: applied.overriddenBase,
      coverOverrides: applied.coverOverrides,
      deltaDocs: applied.deltaDocs,
      deltaPostings: deltaPostings,
      tags: tags,
      tagByBit: tagByBit,
      authorOverrides: authorOverrides,
      authorNameCache: {},
      dict: ngramDict,
      indexShards: indexShards,
      indexCache: initialIndexCache != null ? Map.of(initialIndexCache) : {},
      shardCache: initialShardCache != null ? Map.of(initialShardCache) : {},
    );

    if (applied.deltaDocs.isNotEmpty) {
      deltaPostings.addAll(
        _buildDeltaPostings(
          applied.deltaDocs,
          baseCount,
          state,
          sep,
          effectiveNgramN,
          ngramDict != null,
        ),
      );
    }
    return state;
  }

  static List<ZmhSearchTag?> _buildTagByBit(List<ZmhSearchTag> tags) {
    final maxBit = tags.fold<int>(-1, (prev, t) => math.max(prev, t.bit));
    final tagByBit = List<ZmhSearchTag?>.filled(maxBit + 1, null);
    for (final tag in tags) {
      if (tag.bit >= 0 && tag.bit < tagByBit.length) {
        tagByBit[tag.bit] = tag;
      }
    }
    return tagByBit;
  }

  static int _binarySearchInt32(Int32List arr, int length, int target) {
    var low = 0;
    var high = length - 1;
    while (low <= high) {
      final mid = (low + high) >> 1;
      final val = arr[mid];
      if (val == target) return mid;
      if (val < target) {
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }
    return -1;
  }

  static int _binarySearchListInt(List<int> arr, int target) {
    var low = 0;
    var high = arr.length - 1;
    while (low <= high) {
      final mid = (low + high) >> 1;
      final val = arr[mid];
      if (val == target) return mid;
      if (val < target) {
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }
    return -1;
  }

  static ({
    Int32List metaIds,
    Uint8List metaFlags,
    Uint32List metaTagBits,
    Uint8List? overriddenBase,
    Map<int, String>? coverOverrides,
    List<ZmhDeltaDoc> deltaDocs,
    int slotCount,
    int activeCount,
  }) _applyDeltas({
    required int baseCount,
    required Int32List baseIds,
    required Uint8List baseFlags,
    required Uint32List baseTagBits,
    required int tagWordCount,
    required List<ZmhDelta> deltas,
    required Map<int, String> authorOverrides,
  }) {
    if (deltas.isEmpty) {
      return (
        metaIds: baseIds,
        metaFlags: baseFlags,
        metaTagBits: baseTagBits,
        overriddenBase: null,
        coverOverrides: null,
        deltaDocs: const [],
        slotCount: baseCount,
        activeCount: baseCount,
      );
    }

    Uint8List? overriddenBase;
    Map<int, String>? coverOverrides;
    final upsertMap = <int, ZmhDeltaDoc>{};

    Uint8List ensureOverriddenBase() =>
        overriddenBase ??= Uint8List(baseCount);

    for (final delta in deltas) {
      if (delta.tagWordCount != tagWordCount) {
        throw FormatException(
          'delta tagWordCount 不匹配：${delta.tagWordCount} != $tagWordCount',
        );
      }
      for (final author in delta.newAuthors) {
        if (author.name.isNotEmpty) {
          authorOverrides[author.id] = author.name;
        }
      }
      for (final deletedId in delta.deletedIds) {
        upsertMap.remove(deletedId);
        coverOverrides?.remove(deletedId);
        final idx = _binarySearchInt32(baseIds, baseCount, deletedId);
        if (idx >= 0) {
          ensureOverriddenBase()[idx] = 1;
        }
      }
      for (final patch in delta.flagsPatches) {
        final existing = upsertMap[patch.comicId];
        if (existing != null) {
          existing.flags = patch.flags;
        } else {
          final idx = _binarySearchInt32(baseIds, baseCount, patch.comicId);
          if (idx >= 0) {
            baseFlags[idx] = patch.flags;
          }
        }
      }
      for (final patch in delta.tagPatches) {
        final existing = upsertMap[patch.comicId];
        if (existing != null) {
          existing.tagWords = Uint32List.fromList(patch.tagWords);
        } else {
          final idx = _binarySearchInt32(baseIds, baseCount, patch.comicId);
          if (idx >= 0 && tagWordCount > 0) {
            baseTagBits.setRange(
              idx * tagWordCount,
              (idx + 1) * tagWordCount,
              patch.tagWords,
            );
          }
        }
      }
      for (final patch in delta.coverPatches) {
        final existing = upsertMap[patch.comicId];
        if (existing != null) {
          existing.cover = patch.cover;
        } else {
          coverOverrides ??= {};
          coverOverrides[patch.comicId] = patch.cover;
        }
      }
      for (final doc in delta.upserts) {
        upsertMap[doc.comicId] = doc.clone();
        coverOverrides?.remove(doc.comicId);
        final idx = _binarySearchInt32(baseIds, baseCount, doc.comicId);
        if (idx >= 0) {
          ensureOverriddenBase()[idx] = 1;
        }
      }
    }

    final deltaDocs = upsertMap.values.toList()
      ..sort((a, b) => a.comicId.compareTo(b.comicId));
    final slotCount = baseCount + deltaDocs.length;

    Int32List metaIds = baseIds;
    Uint8List metaFlags = baseFlags;
    Uint32List metaTagBits = baseTagBits;

    if (deltaDocs.isNotEmpty) {
      metaIds = Int32List(slotCount)..setRange(0, baseCount, baseIds);
      metaFlags = Uint8List(slotCount)..setRange(0, baseCount, baseFlags);
      metaTagBits = Uint32List(slotCount * tagWordCount)
        ..setRange(0, baseCount * tagWordCount, baseTagBits);
      for (var i = 0; i < deltaDocs.length; i++) {
        final d = deltaDocs[i];
        final slot = baseCount + i;
        metaIds[slot] = d.comicId;
        metaFlags[slot] = d.flags;
        if (tagWordCount > 0) {
          metaTagBits.setRange(
            slot * tagWordCount,
            (slot + 1) * tagWordCount,
            d.tagWords,
          );
        }
      }
    }

    var overriddenCount = 0;
    final overridden = overriddenBase;
    if (overridden != null) {
      for (var i = 0; i < baseCount; i++) {
        if (overridden[i] == 1) overriddenCount++;
      }
    }
    final activeCount = baseCount - overriddenCount + deltaDocs.length;

    return (
      metaIds: metaIds,
      metaFlags: metaFlags,
      metaTagBits: metaTagBits,
      overriddenBase: overriddenBase,
      coverOverrides: coverOverrides,
      deltaDocs: deltaDocs,
      slotCount: slotCount,
      activeCount: activeCount,
    );
  }

  static Map<int, List<int>> _buildDeltaPostings(
    List<ZmhDeltaDoc> deltaDocs,
    int baseCount,
    ZmhSearchIndexState state,
    String sep,
    int ngramN,
    bool includeAuthors,
  ) {
    final postings = <int, List<int>>{};
    final seenKeys = <int>{};

    void indexText(String text) {
      final norm = ZmhSearchIndexService.normalizeQuery(text);
      if (norm.length < ngramN) return;
      for (var i = 0; i <= norm.length - ngramN; i++) {
        final key =
            ZmhSearchIndexService.encodeTwoGram(norm.substring(i, i + ngramN));
        if (key != null) seenKeys.add(key);
      }
    }

    for (var i = 0; i < deltaDocs.length; i++) {
      final doc = deltaDocs[i];
      final slot = baseCount + i;
      seenKeys.clear();
      if (doc.title.isNotEmpty) {
        indexText(doc.title);
      }
      if (doc.aliasesText.isNotEmpty) {
        for (final alias in doc.aliasesText.split(sep)) {
          if (alias.isNotEmpty) indexText(alias);
        }
      }
      if (includeAuthors) {
        for (final authorId in doc.authorIds) {
          final name = state.lookupAuthorName(authorId);
          if (name.isNotEmpty) indexText(name);
        }
      }
      for (final key in seenKeys) {
        (postings[key] ??= []).add(slot);
      }
    }
    return postings;
  }

  String lookupAuthorName(int authorId) {
    final override = authorOverrides[authorId];
    if (override != null) return override;
    final cached = authorNameCache[authorId];
    if (cached != null) return cached;
    final dict = authorsDict;
    if (dict == null) return '';
    final idx = _binarySearchListInt(dict.ids, authorId);
    if (idx < 0) return '';
    final name = dict.nulTerminated
        ? ZmhSearchIndexService.decodeNulSlice(
            dict.namesPool,
            dict.namesOffsets,
            idx,
          )
        : ZmhSearchIndexService.decodeSlice(
            dict.namesPool,
            dict.namesOffsets,
            idx,
          );
    authorNameCache[authorId] = name;
    return name;
  }

  void invalidateAuthorIndex() {
    _authorSearchIndex = null;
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

  int _coverShardIndex(int doc) {
    final shift = coverShardShift;
    return shift != null ? (doc >> shift) : (doc ~/ coverShardDocs);
  }

  int _coverLocalIndex(int doc, int shardIdx) {
    return coverShardShift != null
        ? (doc & coverShardMask)
        : (doc - shardIdx * coverShardDocs);
  }
}

/// 本地移植自 https://zmh.shadows.de5.net 的全量漫画离线索引检索引擎
class ZmhSearchIndexService extends GetxService {
  static ZmhSearchIndexService get instance =>
      Get.find<ZmhSearchIndexService>();

  static const String baseUrl = 'https://zmh.shadows.de5.net';
  static const List<String> _coverExts = ['jpg', 'png', 'gif', 'jpeg'];
  static final List<String> _hexBytes = List<String>.generate(
    256,
    (i) => i.toRadixString(16).padLeft(2, '0'),
    growable: false,
  );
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

  List<ZmhManifestAsset> _parseAssetList(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .map((e) => ZmhManifestAsset.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<List<Uint8List>> _fetchAssetsWithConcurrency(
    Directory cacheDir,
    List<ZmhManifestAsset> assets, {
    int concurrency = 6,
    void Function(int loaded, int total)? onProgress,
  }) async {
    if (assets.isEmpty) return const [];
    final results = List<Uint8List?>.filled(assets.length, null);
    var nextIndex = 0;
    var loadedCount = 0;
    final workerCount = math.min(math.max(1, concurrency), assets.length);
    final workers = List.generate(workerCount, (_) async {
      while (true) {
        final idx = nextIndex++;
        if (idx >= assets.length) return;
        results[idx] = await _fetchOrCacheAsset(cacheDir, assets[idx]);
        loadedCount++;
        onProgress?.call(loadedCount, assets.length);
      }
    });
    await Future.wait(workers);
    return results.map((e) => e!).toList();
  }

  Future<void> _loadIndexInternal({required bool forceRefresh}) async {
    isLoading.value = true;
    errorMessage.value = '';
    statusText.value = '加载索引清单…';

    try {
      final cacheDir = await _getCacheDir();
      final prevState = _state;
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
      final baseCount = (stats['baseCount'] as num?)?.toInt() ?? totalCount;
      final ngramN = math.max(2, (stats['ngramN'] as num?)?.toInt() ?? 2);
      final metaShardDocs =
          (stats['metaShardDocs'] as num?)?.toInt() ?? baseCount;
      final coverShardDocs =
          (stats['coverShardDocs'] as num?)?.toInt() ?? math.max(1, baseCount);
      final assetsMap = Map<String, dynamic>.from(manifest['assets'] as Map);

      final tagsAsset = ZmhManifestAsset.fromJson(
        Map<String, dynamic>.from(assetsMap['tags'] as Map),
      );
      final authorsAsset = ZmhManifestAsset.fromJson(
        Map<String, dynamic>.from(assetsMap['authors'] as Map),
      );
      final rawDict = assetsMap['dict'];
      final ZmhManifestAsset? dictAsset = rawDict is Map
          ? ZmhManifestAsset.fromJson(Map<String, dynamic>.from(rawDict))
          : null;
      final deltaAssets = _parseAssetList(assetsMap['deltas']);

      final rawIndexShards = assetsMap['indexShards'];
      final List<ZmhManifestAsset> indexAssets;
      if (rawIndexShards is List && rawIndexShards.isNotEmpty) {
        indexAssets = _parseAssetList(rawIndexShards);
      } else if (assetsMap['index'] is Map) {
        indexAssets = [
          ZmhManifestAsset.fromJson(
            Map<String, dynamic>.from(assetsMap['index'] as Map),
          ),
        ];
      } else {
        throw Exception('manifest 缺少 index/indexShards');
      }

      final rawMetaCore = assetsMap['metaCore'];
      final rawMetaText = assetsMap['metaText'];
      final rawMetaCoverShards = assetsMap['metaCoverShards'];
      final isColumnar = rawMetaCore is Map &&
          rawMetaText is Map &&
          rawMetaCoverShards is List &&
          rawMetaCoverShards.isNotEmpty;

      final validHashes = <String>{
        tagsAsset.sha256,
        authorsAsset.sha256,
        if (dictAsset != null) dictAsset.sha256,
        ...deltaAssets.map((e) => e.sha256),
        ...indexAssets.map((e) => e.sha256),
      };

      final ZmhSearchIndexState builtState;
      final List<ZmhSearchTag> parsedTags;

      if (isColumnar) {
        final metaCoreAsset = ZmhManifestAsset.fromJson(
          Map<String, dynamic>.from(rawMetaCore),
        );
        final metaTextAsset = ZmhManifestAsset.fromJson(
          Map<String, dynamic>.from(rawMetaText),
        );
        final metaCoverAssets = _parseAssetList(rawMetaCoverShards);
        validHashes.add(metaCoreAsset.sha256);
        validHashes.add(metaTextAsset.sha256);
        validHashes.addAll(metaCoverAssets.map((e) => e.sha256));

        statusText.value = '加载核心索引…';
        final toFetch = <ZmhManifestAsset>[
          tagsAsset,
          metaCoreAsset,
          ?dictAsset,
          ...deltaAssets,
        ];
        final fetched = await _fetchAssetsWithConcurrency(
          cacheDir,
          toFetch,
          concurrency: 6,
          onProgress: (loaded, total) {
            statusText.value = '加载核心索引… ($loaded/$total)';
          },
        );

        statusText.value = '解析本地索引…';
        var cursor = 0;
        final tagsBytes = fetched[cursor++];
        final metaCoreBytes = fetched[cursor++];
        final dictBytes = dictAsset != null ? fetched[cursor++] : null;
        final deltaBytesList = fetched.sublist(cursor);

        final tagsJson = Map<String, dynamic>.from(
          jsonDecode(utf8.decode(tagsBytes)) as Map,
        );
        parsedTags = ((tagsJson['tags'] as List?) ?? const [])
            .map(
                (e) => ZmhSearchTag.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        final parsedMetaCore = parseMetaCore(metaCoreBytes);
        if (parsedMetaCore.count != baseCount) {
          throw FormatException(
            'meta-core 条目数不匹配：${parsedMetaCore.count} != $baseCount',
          );
        }
        final parsedDict = dictBytes != null ? parseNgramDict(dictBytes) : null;
        final parsedDeltas = deltaBytesList.map(parseDelta).toList();

        // Reuse already-parsed in-memory assets when hashes match.
        ZmhMetaText? reusedMetaText;
        ZmhAuthorsDict? reusedAuthors;
        final reusedCoverCache = <int, List<String>>{};
        final reusedShardCache = <int, ZmhIndexShard>{};
        final reusedIndexCache = <int, Uint8List>{};

        if (prevState != null) {
          if (prevState.metaText != null &&
              prevState.metaTextAsset?.sha256 == metaTextAsset.sha256) {
            reusedMetaText = prevState.metaText;
          }
          if (prevState.authorsDict != null &&
              prevState.authorsAsset?.sha256 == authorsAsset.sha256) {
            reusedAuthors = prevState.authorsDict;
          }
          if (prevState.metaCoverCache.isNotEmpty) {
            final byHash = <String, List<String>>{};
            for (var i = 0; i < prevState.metaCoverAssets.length; i++) {
              final cached = prevState.metaCoverCache[i];
              if (cached != null) {
                byHash[prevState.metaCoverAssets[i].sha256] = cached;
              }
            }
            for (var i = 0; i < metaCoverAssets.length; i++) {
              final cached = byHash[metaCoverAssets[i].sha256];
              if (cached != null) reusedCoverCache[i] = cached;
            }
          }
          if (parsedDict == null && prevState.dict == null) {
            final byHash = <String, ZmhIndexShard>{};
            for (var i = 0; i < prevState.indexShards.length; i++) {
              final cached = prevState.shardCache[i];
              if (cached != null) {
                byHash[prevState.indexShards[i].sha256] = cached;
              }
            }
            for (var i = 0; i < indexAssets.length; i++) {
              final cached = byHash[indexAssets[i].sha256];
              if (cached != null) reusedShardCache[i] = cached;
            }
          } else if (parsedDict != null && prevState.dict != null) {
            final byHash = <String, Uint8List>{};
            for (var i = 0; i < prevState.indexShards.length; i++) {
              final cached = prevState.indexCache[i];
              if (cached != null) {
                byHash[prevState.indexShards[i].sha256] = cached;
              }
            }
            for (var i = 0; i < indexAssets.length; i++) {
              final cached = byHash[indexAssets[i].sha256];
              if (cached != null) reusedIndexCache[i] = cached;
            }
          }
        }

        builtState = ZmhSearchIndexState.buildFromColumnar(
          metaCore: parsedMetaCore,
          tags: parsedTags,
          indexShards: indexAssets,
          metaTextAsset: metaTextAsset,
          authorsAsset: authorsAsset,
          metaCoverAssets: metaCoverAssets,
          coverShardDocs: coverShardDocs,
          metaText: reusedMetaText,
          authorsDict: reusedAuthors,
          ngramDict: parsedDict,
          deltas: parsedDeltas,
          ngramN: ngramN,
          initialCoverCache: reusedCoverCache,
          initialShardCache: reusedShardCache,
          initialIndexCache: reusedIndexCache,
        );
      } else {
        final rawMetaShards = assetsMap['metaShards'];
        final List<ZmhManifestAsset> metaAssets;
        if (rawMetaShards is List && rawMetaShards.isNotEmpty) {
          metaAssets = _parseAssetList(rawMetaShards);
        } else if (assetsMap['meta'] is Map) {
          metaAssets = [
            ZmhManifestAsset.fromJson(
              Map<String, dynamic>.from(assetsMap['meta'] as Map),
            ),
          ];
        } else {
          throw Exception('manifest 缺少 meta/metaShards');
        }
        validHashes.addAll(metaAssets.map((e) => e.sha256));

        statusText.value = '加载标签与词典…';
        final toFetch = <ZmhManifestAsset>[
          tagsAsset,
          authorsAsset,
          ?dictAsset,
          ...metaAssets,
          ...deltaAssets,
        ];
        final fetched = await _fetchAssetsWithConcurrency(
          cacheDir,
          toFetch,
          concurrency: 6,
          onProgress: (loaded, total) {
            statusText.value = '加载漫画索引分片… ($loaded/$total)';
          },
        );

        statusText.value = '解析本地索引…';
        var cursor = 0;
        final tagsBytes = fetched[cursor++];
        final authorsBytes = fetched[cursor++];
        final dictBytes = dictAsset != null ? fetched[cursor++] : null;
        final metaBytesList = fetched.sublist(cursor, cursor + metaAssets.length);
        cursor += metaAssets.length;
        final deltaBytesList = fetched.sublist(cursor);

        final tagsJson = Map<String, dynamic>.from(
          jsonDecode(utf8.decode(tagsBytes)) as Map,
        );
        parsedTags = ((tagsJson['tags'] as List?) ?? const [])
            .map(
                (e) => ZmhSearchTag.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        final parsedAuthors = parseAuthorsDict(authorsBytes);
        final parsedDict = dictBytes != null ? parseNgramDict(dictBytes) : null;
        final parsedMetaShards = metaBytesList.map(parseMetaShard).toList();
        final parsedDeltas = deltaBytesList.map(parseDelta).toList();

        builtState = ZmhSearchIndexState.build(
          totalCount: baseCount,
          metaShardDocs: metaShardDocs,
          tags: parsedTags,
          authorsDict: parsedAuthors,
          ngramDict: parsedDict,
          metaShards: parsedMetaShards,
          indexShards: indexAssets,
          authorsAsset: authorsAsset,
          deltas: parsedDeltas,
          ngramN: ngramN,
        );
      }

      _state = builtState;
      tags.assignAll(parsedTags);
      isReady.value = true;
      statusText.value = '已加载 ${builtState.activeCount} 部漫画索引';

      if (builtState.metaFormat == 'columnar') {
        unawaited(_ensureTextAndAuthors(builtState).catchError((Object e) {
          Log.logPrint(e);
        }));
      }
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
      final length = await file.length();
      if (asset.bytes == 0 || length > 0) {
        return await file.readAsBytes();
      }
    }

    final urlPath = asset.path.startsWith('/') ? asset.path : '/${asset.path}';
    final response = await _dio.get<List<int>>(
      urlPath,
      options: Options(responseType: ResponseType.bytes),
    );
    var bytes = Uint8List.fromList(response.data ?? const []);
    bytes = maybeGunzip(bytes);
    try {
      final tmpFile = File('${file.path}.tmp');
      await tmpFile.writeAsBytes(bytes, flush: true);
      await tmpFile.rename(file.path);
    } catch (e) {
      Log.logPrint(e);
      try {
        await file.writeAsBytes(bytes, flush: true);
      } catch (e2) {
        Log.logPrint(e2);
      }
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

  Future<void> _ensureTextAndAuthors(ZmhSearchIndexState state) async {
    if (state.metaFormat != 'columnar') return;
    if (state.metaText != null && state.authorsDict != null) return;
    final inflight = state._textAndAuthorsInflight;
    if (inflight != null) {
      await inflight;
      return;
    }
    final future = () async {
      final cacheDir = await _getCacheDir();
      final needText = state.metaText == null && state.metaTextAsset != null;
      final needAuthors =
          state.authorsDict == null && state.authorsAsset != null;
      final toFetch = <ZmhManifestAsset>[
        if (needText) state.metaTextAsset!,
        if (needAuthors) state.authorsAsset!,
      ];
      if (toFetch.isEmpty) return;
      final bytesList = await _fetchAssetsWithConcurrency(cacheDir, toFetch);
      var idx = 0;
      if (needText) {
        final parsed = parseMetaText(bytesList[idx++]);
        if (parsed.count != state.baseCount) {
          throw FormatException(
            'meta-text 条目数不匹配：${parsed.count} != ${state.baseCount}',
          );
        }
        state.metaText = parsed;
      }
      if (needAuthors) {
        state.authorsDict = parseAuthorsDict(bytesList[idx++]);
        state.authorNameCache.clear();
        state.invalidateAuthorIndex();
      }
    }();
    state._textAndAuthorsInflight = future;
    try {
      await future;
    } finally {
      if (identical(state._textAndAuthorsInflight, future)) {
        state._textAndAuthorsInflight = null;
      }
    }
  }

  Future<void> _loadIndexShard(
    ZmhSearchIndexState state,
    int shardId,
  ) async {
    if (state.dict != null) {
      if (state.indexCache.containsKey(shardId)) return;
    } else {
      if (state.shardCache.containsKey(shardId)) return;
    }
    final inflight = state._indexInflight[shardId];
    if (inflight != null) {
      await inflight;
      return;
    }

    final future = () async {
      if (shardId < 0 || shardId >= state.indexShards.length) {
        throw RangeError('索引分片不存在: $shardId');
      }
      final cacheDir = await _getCacheDir();
      final bytes =
          await _fetchOrCacheAsset(cacheDir, state.indexShards[shardId]);
      if (state.dict != null) {
        state.indexCache[shardId] = bytes;
      } else {
        state.shardCache[shardId] = parseSelfContainedIndexShard(bytes);
      }
    }();
    state._indexInflight[shardId] = future;
    try {
      await future;
    } finally {
      state._indexInflight.remove(shardId);
    }
  }

  Future<void> _ensureIndexShardsForTerms(
    ZmhSearchIndexState state,
    List<String> terms,
  ) async {
    if (terms.isEmpty) return;
    final neededShards = <int>{};
    final dict = state.dict;
    final shardCount = state.indexShards.length;
    for (final term in terms) {
      for (final gram in buildNgrams(term, state.ngramN)) {
        final key = encodeTwoGram(gram);
        if (key == null) continue;
        if (dict != null) {
          final idx = binarySearchKey(dict.keys, key);
          if (idx >= 0) {
            final shardId = dict.shardIds[idx];
            if (!state.indexCache.containsKey(shardId)) {
              neededShards.add(shardId);
            }
          }
        } else {
          final shardId = shardForTokenKey(key, shardCount);
          if (!state.shardCache.containsKey(shardId)) {
            neededShards.add(shardId);
          }
        }
      }
    }
    if (neededShards.isEmpty) return;
    statusText.value = '下载词条检索分片…';
    await Future.wait(
      neededShards.map((shardId) => _loadIndexShard(state, shardId)),
    );
    statusText.value = '已加载 ${state.activeCount} 部漫画索引';
  }

  Future<List<String>> _loadCoverShard(
    ZmhSearchIndexState state,
    int shardId,
  ) async {
    final cached = state.metaCoverCache[shardId];
    if (cached != null) return cached;
    final inflight = state._metaCoverInflight[shardId];
    if (inflight != null) return inflight;

    final future = () async {
      if (shardId < 0 || shardId >= state.metaCoverAssets.length) {
        return const <String>[];
      }
      final cacheDir = await _getCacheDir();
      final bytes =
          await _fetchOrCacheAsset(cacheDir, state.metaCoverAssets[shardId]);
      final covers = parseMetaCoverShard(bytes);
      state.metaCoverCache[shardId] = covers;
      return covers;
    }();
    state._metaCoverInflight[shardId] = future;
    try {
      return await future;
    } finally {
      state._metaCoverInflight.remove(shardId);
    }
  }

  Future<void> _ensureCoverShardsForDocs(
    ZmhSearchIndexState state,
    List<int> docs,
  ) async {
    if (state.metaFormat != 'columnar' || docs.isEmpty) return;
    final neededShards = <int>{};
    for (final doc in docs) {
      if (doc >= state.baseCount) continue;
      final comicId = state.metaIds[doc];
      if (state.coverOverrides?.containsKey(comicId) ?? false) continue;
      final shardId = state._coverShardIndex(doc);
      if (!state.metaCoverCache.containsKey(shardId)) {
        neededShards.add(shardId);
      }
    }
    if (neededShards.isEmpty) return;
    await Future.wait(
      neededShards.map((shardId) => _loadCoverShard(state, shardId)),
    );
  }

  bool _isNotFoundError(Object error) {
    return error is DioException && error.response?.statusCode == 404;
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
    return _searchWithRetry(
      keyword: keyword,
      selectedTagBits: selectedTagBits,
      page: page,
      pageSize: pageSize,
      sort: sort,
      allowRetryOn404: true,
    );
  }

  Future<List<SearchComicItem>> _searchWithRetry({
    required String keyword,
    required Set<int> selectedTagBits,
    required int page,
    required int pageSize,
    required String sort,
    required bool allowRetryOn404,
  }) async {
    final state = _state;
    if (state == null) return const [];

    try {
      final parsedQuery = parseQuery(keyword);
      final allTerms = [...parsedQuery.include, ...parsedQuery.exclude];
      await Future.wait([
        _ensureTextAndAuthors(state),
        _ensureIndexShardsForTerms(state, allTerms),
      ]);

      final pageDocIds = searchDocIdsInState(
        state,
        keyword: keyword,
        selectedTagBits: selectedTagBits,
        page: page,
        pageSize: pageSize,
        sort: sort,
      );
      if (pageDocIds.isEmpty) return const [];

      await _ensureCoverShardsForDocs(state, pageDocIds);
      return [
        for (final doc in pageDocIds) buildSearchItem(state, doc),
      ];
    } catch (e) {
      if (allowRetryOn404 && _isNotFoundError(e)) {
        await ensureLoaded(forceRefresh: true);
        return _searchWithRetry(
          keyword: keyword,
          selectedTagBits: selectedTagBits,
          page: page,
          pageSize: pageSize,
          sort: sort,
          allowRetryOn404: false,
        );
      }
      rethrow;
    }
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

  static ({int value, int nextPos}) _readVarint(
    Uint8List bytes,
    int pos, {
    int maxShift = 28,
    String errorLabel = 'varint',
  }) {
    var shift = 0;
    var value = 0;
    while (true) {
      if (pos >= bytes.length) {
        throw FormatException('$errorLabel 截断');
      }
      final b = bytes[pos++];
      value = (value | ((b & 0x7F) << shift)) & 0xFFFFFFFF;
      if ((b & 0x80) == 0) {
        return (value: value, nextPos: pos);
      }
      shift += 7;
      if (shift > maxShift) {
        throw FormatException('$errorLabel 过长');
      }
    }
  }

  static ({String value, int nextPos}) _readNulString(
    Uint8List bytes,
    int pos, {
    String errorLabel = '字符串',
  }) {
    final start = pos;
    while (pos < bytes.length && bytes[pos] != 0) {
      pos++;
    }
    if (pos >= bytes.length) {
      throw FormatException('$errorLabel 截断');
    }
    final value = pos > start
        ? utf8.decode(Uint8List.sublistView(bytes, start, pos))
        : '';
    return (value: value, nextPos: pos + 1);
  }

  static Uint32List _scanNulPool(Uint8List pool, int count) {
    final offsets = Uint32List(count + 1);
    var pos = 0;
    final len = pool.length;
    for (var i = 0; i < count; i++) {
      offsets[i] = pos;
      while (pos < len && pool[pos] != 0) {
        pos++;
      }
      if (pos >= len) {
        throw FormatException('NUL 字符串池截断');
      }
      pos++;
    }
    offsets[count] = pos;
    return offsets;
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

  static ZmhMetaCore parseMetaCore(Uint8List rawBytes) {
    final root = _ensureAlignedRoot(rawBytes);
    if (root.length < 16) {
      throw FormatException('meta-core 文件过小');
    }
    if (root[0] != 90 || root[1] != 77 || root[2] != 72 || root[3] != 99) {
      throw FormatException('meta-core magic 不匹配');
    }
    final view = ByteData.sublistView(root);
    final version = view.getUint16(4, Endian.little);
    if (version != 1) {
      throw FormatException('meta-core version 不支持：$version');
    }
    final count = view.getUint32(8, Endian.little);
    final tagWordCount = view.getUint32(12, Endian.little);

    var pos = 16;
    final ids = Int32List(count);
    var runningId = 0;
    for (var i = 0; i < count; i++) {
      final res = _readVarint(root, pos, errorLabel: 'meta-core ids');
      pos = res.nextPos;
      runningId += res.value;
      ids[i] = runningId;
    }
    pos = _align4(pos);

    final tagBitsBytes = count * tagWordCount * 4;
    if (pos + tagBitsBytes + count > root.length) {
      throw FormatException('meta-core 数据截断');
    }
    final tagBits = Uint32List.view(
      root.buffer,
      root.offsetInBytes + pos,
      count * tagWordCount,
    );
    pos += tagBitsBytes;
    final flags = Uint8List.sublistView(root, pos, pos + count);

    return ZmhMetaCore(
      count: count,
      tagWordCount: tagWordCount,
      ids: ids,
      tagBits: tagBits,
      flags: flags,
    );
  }

  static ZmhMetaText parseMetaText(Uint8List rawBytes) {
    final root = _ensureAlignedRoot(rawBytes);
    if (root.length < 20) {
      throw FormatException('meta-text 文件过小');
    }
    if (root[0] != 90 || root[1] != 77 || root[2] != 72 || root[3] != 116) {
      throw FormatException('meta-text magic 不匹配');
    }
    final view = ByteData.sublistView(root);
    final version = view.getUint16(4, Endian.little);
    if (version != 1) {
      throw FormatException('meta-text version 不支持：$version');
    }
    final sepCode = view.getUint16(6, Endian.little);
    final count = view.getUint32(8, Endian.little);
    final titlesLen = view.getUint32(12, Endian.little);
    final aliasesLen = view.getUint32(16, Endian.little);

    var pos = 20;
    if (pos + titlesLen + aliasesLen + count > root.length) {
      throw FormatException('meta-text 数据截断');
    }
    final titlesPool = Uint8List.sublistView(root, pos, pos + titlesLen);
    final titlesOffsets = _scanNulPool(titlesPool, count);
    pos += titlesLen;

    final aliasesPool = Uint8List.sublistView(root, pos, pos + aliasesLen);
    final aliasesOffsets = _scanNulPool(aliasesPool, count);
    pos += aliasesLen;

    final authorCounts = Uint8List.sublistView(root, pos, pos + count);
    pos += count;

    final authorIdsOffsets = Uint32List(count + 1);
    var totalAuthorRefs = 0;
    for (var i = 0; i < count; i++) {
      authorIdsOffsets[i] = totalAuthorRefs;
      totalAuthorRefs += authorCounts[i];
    }
    authorIdsOffsets[count] = totalAuthorRefs;

    final authorIdsPool = Uint32List(totalAuthorRefs);
    for (var i = 0; i < totalAuthorRefs; i++) {
      final res = _readVarint(root, pos, errorLabel: 'meta-text authorIds');
      pos = res.nextPos;
      authorIdsPool[i] = res.value;
    }

    return ZmhMetaText(
      count: count,
      sep: sepCode == 0 ? ' ' : String.fromCharCode(sepCode),
      titlesOffsets: titlesOffsets,
      titlesPool: titlesPool,
      aliasesOffsets: aliasesOffsets,
      aliasesPool: aliasesPool,
      authorIdsOffsets: authorIdsOffsets,
      authorIdsPool: authorIdsPool,
    );
  }

  static List<String> parseMetaCoverShard(Uint8List rawBytes) {
    final root = _ensureAlignedRoot(rawBytes);
    if (root.length < 20) {
      throw FormatException('meta-cover 文件过小');
    }
    if (root[0] != 90 || root[1] != 77 || root[2] != 72 || root[3] != 118) {
      throw FormatException('meta-cover magic 不匹配');
    }
    final view = ByteData.sublistView(root);
    final version = view.getUint16(4, Endian.little);
    if (version != 1) {
      throw FormatException('meta-cover version 不支持：$version');
    }
    final count = view.getUint32(8, Endian.little);
    final baseCount = view.getUint32(12, Endian.little);
    final prefixCount = view.getUint32(16, Endian.little);

    var pos = 20;
    final bases = List<String>.filled(baseCount, '');
    for (var i = 0; i < baseCount; i++) {
      final res = _readNulString(root, pos, errorLabel: 'meta-cover base');
      bases[i] = res.value;
      pos = res.nextPos;
    }
    final prefixes = List<String>.filled(prefixCount, '');
    for (var i = 0; i < prefixCount; i++) {
      final res = _readNulString(root, pos, errorLabel: 'meta-cover prefix');
      prefixes[i] = res.value;
      pos = res.nextPos;
    }

    if (pos + count > root.length) {
      throw FormatException('meta-cover modes 截断');
    }
    final modes = Uint8List.sublistView(root, pos, pos + count);
    pos += count;

    final List<int> baseIds;
    if (baseCount <= 255) {
      if (pos + count > root.length) {
        throw FormatException('meta-cover baseIds 截断');
      }
      baseIds = Uint8List.sublistView(root, pos, pos + count);
      pos += count;
    } else {
      if (pos + count * 2 > root.length) {
        throw FormatException('meta-cover baseIds 截断');
      }
      final list = Uint16List(count);
      for (var i = 0; i < count; i++) {
        list[i] = view.getUint16(pos, Endian.little);
        pos += 2;
      }
      baseIds = list;
    }

    var prefixedCount = 0;
    var hex16Count = 0;
    var numCount = 0;
    for (var i = 0; i < count; i++) {
      final kind = modes[i] & 3;
      if (kind == 1) {
        prefixedCount++;
        hex16Count++;
      } else if (kind == 2) {
        prefixedCount++;
        numCount++;
      }
    }

    final List<int> prefixIds;
    if (prefixCount <= 255) {
      if (pos + prefixedCount > root.length) {
        throw FormatException('meta-cover prefixIds 截断');
      }
      prefixIds = Uint8List.sublistView(root, pos, pos + prefixedCount);
      pos += prefixedCount;
    } else {
      if (pos + prefixedCount * 2 > root.length) {
        throw FormatException('meta-cover prefixIds 截断');
      }
      final list = Uint16List(prefixedCount);
      for (var i = 0; i < prefixedCount; i++) {
        list[i] = view.getUint16(pos, Endian.little);
        pos += 2;
      }
      prefixIds = list;
    }

    final hexStart = pos;
    if (hexStart + hex16Count * 16 > root.length) {
      throw FormatException('meta-cover hex16 截断');
    }
    pos += hex16Count * 16;

    final nums = List<String>.filled(numCount, '');
    var runningNum = BigInt.zero;
    for (var i = 0; i < numCount; i++) {
      var shift = 0;
      var encoded = BigInt.zero;
      while (true) {
        if (pos >= root.length) {
          throw FormatException('meta-cover num varint 截断');
        }
        final b = root[pos++];
        encoded |= BigInt.from(b & 0x7F) << shift;
        if ((b & 0x80) == 0) break;
        shift += 7;
      }
      final delta =
          encoded.isEven ? (encoded >> 1) : -((encoded + BigInt.one) >> 1);
      runningNum += delta;
      nums[i] = runningNum.toString();
    }

    final covers = List<String>.filled(count, '');
    var prefixIdx = 0;
    var hexIdx = 0;
    var numIdx = 0;
    for (var i = 0; i < count; i++) {
      final baseId = baseIds[i];
      final base = (baseId >= 0 && baseId < bases.length) ? bases[baseId] : '';
      final mode = modes[i];
      final kind = mode & 3;
      String path;
      if (kind == 1) {
        final pid = prefixIds[prefixIdx++];
        final prefix = (pid >= 0 && pid < prefixes.length) ? prefixes[pid] : '';
        final ext = _coverExts[(mode >> 2) & 3];
        final hOff = hexStart + hexIdx * 16;
        hexIdx++;
        final sb = StringBuffer('/');
        sb.write(prefix);
        sb.write('/');
        for (var j = 0; j < 16; j++) {
          sb.write(_hexBytes[root[hOff + j]]);
        }
        sb.write('.');
        sb.write(ext);
        path = sb.toString();
      } else if (kind == 2) {
        final pid = prefixIds[prefixIdx++];
        final prefix = (pid >= 0 && pid < prefixes.length) ? prefixes[pid] : '';
        final ext = _coverExts[(mode >> 2) & 3];
        path = '/$prefix/${nums[numIdx++]}.$ext';
      } else {
        final res = _readNulString(root, pos, errorLabel: 'meta-cover raw');
        path = res.value;
        pos = res.nextPos;
      }
      covers[i] = base.isNotEmpty ? '$base$path' : path;
    }
    return covers;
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
      final res = _readVarint(root, pos, errorLabel: 'meta ids');
      pos = res.nextPos;
      runningId += res.value;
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
    final count = view.getUint32(8, Endian.little);

    if (version == 1) {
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
        nulTerminated: false,
      );
    }

    if (version == 2) {
      final poolLen = view.getUint32(12, Endian.little);
      var pos = 16;
      final ids = Uint32List(count);
      var runningId = 0;
      for (var i = 0; i < count; i++) {
        final res = _readVarint(root, pos, errorLabel: 'authors.dict v2 id');
        pos = res.nextPos;
        runningId = (runningId + res.value) & 0xFFFFFFFF;
        ids[i] = runningId;
      }
      if (pos + poolLen > root.length) {
        throw FormatException('authors.dict v2 名称池截断');
      }
      final namesPool = Uint8List.sublistView(root, pos, pos + poolLen);
      final namesOffsets = _scanNulPool(namesPool, count);

      return ZmhAuthorsDict(
        count: count,
        ids: ids,
        namesOffsets: namesOffsets,
        namesPool: namesPool,
        nulTerminated: true,
      );
    }

    throw FormatException('authors.dict version 不支持：$version');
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

  static ZmhIndexShard parseSelfContainedIndexShard(Uint8List rawBytes) {
    final root = _ensureAlignedRoot(rawBytes);
    if (root.length < 28) {
      throw FormatException('index 分片文件过小');
    }
    if (root[0] != 90 || root[1] != 77 || root[2] != 72 || root[3] != 105) {
      throw FormatException('index 分片 magic 不匹配');
    }
    final view = ByteData.sublistView(root);
    final version = view.getUint16(4, Endian.little);
    if (version != 1) {
      throw FormatException('index 分片 version 不支持：$version');
    }
    final n = view.getUint16(6, Endian.little);
    final shardId = view.getUint16(8, Endian.little);
    final shardCount = view.getUint16(10, Endian.little);
    final singleCount = view.getUint32(12, Endian.little);
    final multiCount = view.getUint32(16, Endian.little);
    final postingsBytes = view.getUint32(20, Endian.little);

    var pos = 28;
    final singleKeys = Uint32List(singleCount);
    var runningKey = 0;
    for (var i = 0; i < singleCount; i++) {
      final res = _readVarint(root, pos, errorLabel: 'index 分片 singleKey');
      pos = res.nextPos;
      runningKey = (runningKey + res.value) & 0xFFFFFFFF;
      singleKeys[i] = runningKey;
    }

    if (pos + singleCount * 3 > root.length) {
      throw FormatException('index 分片 singleDocs 截断');
    }
    final singleDocs = Uint32List(singleCount);
    for (var i = 0; i < singleCount; i++) {
      singleDocs[i] = (root[pos] | (root[pos + 1] << 8) | (root[pos + 2] << 16)) &
          0xFFFFFFFF;
      pos += 3;
    }

    final multiKeys = Uint32List(multiCount);
    runningKey = 0;
    for (var i = 0; i < multiCount; i++) {
      final res = _readVarint(root, pos, errorLabel: 'index 分片 multiKey');
      pos = res.nextPos;
      runningKey = (runningKey + res.value) & 0xFFFFFFFF;
      multiKeys[i] = runningKey;
    }

    final multiOffsets = Uint32List(multiCount);
    final multiLengths = Uint32List(multiCount);
    var totalPostings = 0;
    for (var i = 0; i < multiCount; i++) {
      final res = _readVarint(root, pos, errorLabel: 'index 分片 length');
      pos = res.nextPos;
      multiOffsets[i] = totalPostings;
      multiLengths[i] = res.value;
      totalPostings += res.value;
    }
    if (totalPostings != postingsBytes || pos + postingsBytes > root.length) {
      throw FormatException('index 分片 postings 长度不匹配');
    }
    final postings = Uint8List.sublistView(root, pos, pos + postingsBytes);

    return ZmhIndexShard(
      n: n,
      shardId: shardId,
      shardCount: shardCount,
      singleKeys: singleKeys,
      singleDocs: singleDocs,
      multiKeys: multiKeys,
      multiOffsets: multiOffsets,
      multiLengths: multiLengths,
      postings: postings,
    );
  }

  static int shardForTokenKey(int key, int shardCount) {
    if (shardCount <= 1) return 0;
    return (((key & 0xFFFFFFFF) * 2654435761) & 0xFFFFFFFF) % shardCount;
  }

  static ZmhDelta parseDelta(Uint8List rawBytes) {
    final root = _ensureAlignedRoot(rawBytes);
    if (root.length < 36) {
      throw FormatException('delta 文件过小');
    }
    if (root[0] != 90 || root[1] != 77 || root[2] != 72 || root[3] != 120) {
      throw FormatException('delta magic 不匹配');
    }
    final view = ByteData.sublistView(root);
    final version = view.getUint16(4, Endian.little);
    if (version != 1) {
      throw FormatException('delta version 不支持：$version');
    }
    final sepCode = view.getUint16(6, Endian.little);
    final tagWordCount = view.getUint32(8, Endian.little);
    final newAuthorsCount = view.getUint32(12, Endian.little);
    final deletedCount = view.getUint32(16, Endian.little);
    final flagsPatchCount = view.getUint32(20, Endian.little);
    final tagPatchCount = view.getUint32(24, Endian.little);
    final coverPatchCount = view.getUint32(28, Endian.little);
    final upsertCount = view.getUint32(32, Endian.little);

    var pos = 36;
    int readDeltaVarint() {
      final res = _readVarint(
        root,
        pos,
        maxShift: 35,
        errorLabel: 'delta varint',
      );
      pos = res.nextPos;
      return res.value;
    }

    String readDeltaString() {
      final res = _readNulString(root, pos, errorLabel: 'delta 字符串');
      pos = res.nextPos;
      return res.value;
    }

    Uint32List readTagWords() {
      final words = Uint32List(tagWordCount);
      if (pos + tagWordCount * 4 > root.length) {
        throw FormatException('delta tagWords 截断');
      }
      for (var i = 0; i < tagWordCount; i++) {
        words[i] = view.getUint32(pos, Endian.little);
        pos += 4;
      }
      return words;
    }

    final newAuthors = <({int id, String name})>[];
    var runningId = 0;
    for (var i = 0; i < newAuthorsCount; i++) {
      runningId += readDeltaVarint();
      newAuthors.add((id: runningId, name: readDeltaString()));
    }

    final deletedIds = <int>[];
    runningId = 0;
    for (var i = 0; i < deletedCount; i++) {
      runningId += readDeltaVarint();
      deletedIds.add(runningId);
    }

    final flagsPatches = <({int comicId, int flags})>[];
    runningId = 0;
    for (var i = 0; i < flagsPatchCount; i++) {
      runningId += readDeltaVarint();
      if (pos >= root.length) {
        throw FormatException('delta flagsPatches 截断');
      }
      final flags = root[pos++];
      flagsPatches.add((comicId: runningId, flags: flags));
    }

    final tagPatches = <({int comicId, Uint32List tagWords})>[];
    runningId = 0;
    for (var i = 0; i < tagPatchCount; i++) {
      runningId += readDeltaVarint();
      tagPatches.add((comicId: runningId, tagWords: readTagWords()));
    }

    final coverPatches = <({int comicId, String cover})>[];
    runningId = 0;
    for (var i = 0; i < coverPatchCount; i++) {
      runningId += readDeltaVarint();
      coverPatches.add((comicId: runningId, cover: readDeltaString()));
    }

    final upserts = <ZmhDeltaDoc>[];
    runningId = 0;
    for (var i = 0; i < upsertCount; i++) {
      runningId += readDeltaVarint();
      if (pos >= root.length) {
        throw FormatException('delta upserts flags 截断');
      }
      final flags = root[pos++];
      final tagWords = readTagWords();
      final title = readDeltaString();
      final cover = readDeltaString();
      final aliasesText = readDeltaString();
      final authorCount = readDeltaVarint();
      final authorIds = <int>[];
      for (var j = 0; j < authorCount; j++) {
        authorIds.add(readDeltaVarint());
      }
      upserts.add(
        ZmhDeltaDoc(
          comicId: runningId,
          flags: flags,
          tagWords: tagWords,
          title: title,
          cover: cover,
          aliasesText: aliasesText,
          authorIds: authorIds,
        ),
      );
    }

    return ZmhDelta(
      sep: sepCode == 0 ? ' ' : String.fromCharCode(sepCode),
      tagWordCount: tagWordCount,
      newAuthors: newAuthors,
      deletedIds: deletedIds,
      flagsPatches: flagsPatches,
      tagPatches: tagPatches,
      coverPatches: coverPatches,
      upserts: upserts,
    );
  }

  static String decodeSlice(Uint8List pool, Uint32List offsets, int index) {
    final start = offsets[index];
    final end = offsets[index + 1];
    if (end <= start) return '';
    return utf8.decode(Uint8List.sublistView(pool, start, end));
  }

  static String decodeNulSlice(Uint8List pool, Uint32List offsets, int index) {
    final start = offsets[index];
    final end = offsets[index + 1] - 1;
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
    return sb.toString().toLowerCase().replaceAll(_nonWordRegExp, '');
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

  static _AuthorSearchIndex _ensureAuthorSearchIndex(ZmhSearchIndexState state) {
    final existing = state._authorSearchIndex;
    if (existing != null) return existing;

    final idToSlot = <int, int>{};
    final authorIds = <int>[];
    final authorNames = <String>[];
    final dict = state.authorsDict;
    final overrides = state.authorOverrides;

    if (dict != null) {
      for (var i = 0; i < dict.count; i++) {
        final id = dict.ids[i];
        final name = overrides.containsKey(id)
            ? (overrides[id] ?? '')
            : (dict.nulTerminated
                ? decodeNulSlice(dict.namesPool, dict.namesOffsets, i)
                : decodeSlice(dict.namesPool, dict.namesOffsets, i));
        if (name.isNotEmpty) {
          idToSlot[id] = authorIds.length;
          authorIds.add(id);
          authorNames.add(name);
        }
      }
    }
    for (final entry in overrides.entries) {
      if (entry.value.isNotEmpty && !idToSlot.containsKey(entry.key)) {
        idToSlot[entry.key] = authorIds.length;
        authorIds.add(entry.key);
        authorNames.add(entry.value);
      }
    }

    final slotCount = authorIds.length;
    final authorIdsBySlot = Uint32List.fromList(authorIds);
    final counts = Uint32List(slotCount);
    final overridden = state.overriddenBase;
    final metaText = state.metaText;

    if (metaText != null) {
      final offsets = metaText.authorIdsOffsets;
      final pool = metaText.authorIdsPool;
      for (var doc = 0; doc < state.baseCount; doc++) {
        if (overridden != null && overridden[doc] == 1) continue;
        final start = offsets[doc];
        final end = offsets[doc + 1];
        for (var p = start; p < end; p++) {
          final slot = idToSlot[pool[p]];
          if (slot != null) counts[slot]++;
        }
      }
    } else {
      var docOffset = 0;
      for (final shard in state.metaShards) {
        final offsets = shard.authorIdsOffsets;
        final pool = shard.authorIdsPool;
        for (var local = 0; local < shard.count; local++) {
          final doc = docOffset + local;
          if (overridden != null && overridden[doc] == 1) continue;
          final start = offsets[local] >> 1;
          final end = offsets[local + 1] >> 1;
          for (var p = start; p < end; p++) {
            final slot = idToSlot[pool[p]];
            if (slot != null) counts[slot]++;
          }
        }
        docOffset += shard.count;
      }
    }

    for (var i = 0; i < state.deltaDocs.length; i++) {
      for (final aid in state.deltaDocs[i].authorIds) {
        final slot = idToSlot[aid];
        if (slot != null) counts[slot]++;
      }
    }

    final authorDocOffsets = Uint32List(slotCount + 1);
    var totalRefs = 0;
    for (var i = 0; i < slotCount; i++) {
      authorDocOffsets[i] = totalRefs;
      totalRefs += counts[i];
    }
    authorDocOffsets[slotCount] = totalRefs;

    final authorDocIds = Int32List(totalRefs);
    final writePos = Uint32List.sublistView(authorDocOffsets, 0, slotCount);
    final cursor = Uint32List.fromList(writePos);

    if (metaText != null) {
      final offsets = metaText.authorIdsOffsets;
      final pool = metaText.authorIdsPool;
      for (var doc = 0; doc < state.baseCount; doc++) {
        if (overridden != null && overridden[doc] == 1) continue;
        final start = offsets[doc];
        final end = offsets[doc + 1];
        for (var p = start; p < end; p++) {
          final slot = idToSlot[pool[p]];
          if (slot != null) {
            authorDocIds[cursor[slot]++] = doc;
          }
        }
      }
    } else {
      var docOffset = 0;
      for (final shard in state.metaShards) {
        final offsets = shard.authorIdsOffsets;
        final pool = shard.authorIdsPool;
        for (var local = 0; local < shard.count; local++) {
          final doc = docOffset + local;
          if (overridden != null && overridden[doc] == 1) continue;
          final start = offsets[local] >> 1;
          final end = offsets[local + 1] >> 1;
          for (var p = start; p < end; p++) {
            final slot = idToSlot[pool[p]];
            if (slot != null) {
              authorDocIds[cursor[slot]++] = doc;
            }
          }
        }
        docOffset += shard.count;
      }
    }

    for (var i = 0; i < state.deltaDocs.length; i++) {
      final doc = state.baseCount + i;
      for (final aid in state.deltaDocs[i].authorIds) {
        final slot = idToSlot[aid];
        if (slot != null) {
          authorDocIds[cursor[slot]++] = doc;
        }
      }
    }

    final ngramN = state.ngramN;
    final authorNgramMap = <int, List<int>>{};
    final authorNormNames = List<String>.filled(slotCount, '');
    final seen = <int>{};
    for (var slot = 0; slot < slotCount; slot++) {
      if (authorDocOffsets[slot + 1] <= authorDocOffsets[slot]) continue;
      final norm = normalizeQuery(authorNames[slot]);
      authorNormNames[slot] = norm;
      if (norm.length < ngramN) continue;
      seen.clear();
      for (var i = 0; i <= norm.length - ngramN; i++) {
        final key = encodeTwoGram(norm.substring(i, i + ngramN));
        if (key != null) seen.add(key);
      }
      for (final key in seen) {
        (authorNgramMap[key] ??= []).add(slot);
      }
    }

    final index = _AuthorSearchIndex(
      authorIdsBySlot: authorIdsBySlot,
      authorNormNames: authorNormNames,
      authorDocOffsets: authorDocOffsets,
      authorDocIds: authorDocIds,
      authorNgramMap: authorNgramMap,
    );
    state._authorSearchIndex = index;
    return index;
  }

  static Set<int>? _findMatchingAuthorIds(
    ZmhSearchIndexState state,
    String normTerm,
  ) {
    if (state.dict != null) return null;
    final authorIndex = _ensureAuthorSearchIndex(state);
    final grams = buildNgrams(normTerm, state.ngramN);
    if (grams.isEmpty) return null;

    List<int>? smallest;
    for (final gram in grams) {
      final key = encodeTwoGram(gram);
      if (key == null) continue;
      final slots = authorIndex.authorNgramMap[key];
      if (slots == null || slots.isEmpty) return const {};
      if (smallest == null || slots.length < smallest.length) {
        smallest = slots;
      }
    }
    if (smallest == null) return const {};

    final result = <int>{};
    for (final slot in smallest) {
      if (authorIndex.authorNormNames[slot].contains(normTerm)) {
        result.add(authorIndex.authorIdsBySlot[slot]);
      }
    }
    return result;
  }

  static bool _docHasAnyAuthor(
    ZmhSearchIndexState state,
    int doc,
    Set<int> authorIds,
  ) {
    if (authorIds.isEmpty) return false;
    if (doc >= state.baseCount) {
      final docAuthors = state.deltaDocs[doc - state.baseCount].authorIds;
      for (final aid in docAuthors) {
        if (authorIds.contains(aid)) return true;
      }
      return false;
    }
    final metaText = state.metaText;
    if (metaText != null) {
      final start = metaText.authorIdsOffsets[doc];
      final end = metaText.authorIdsOffsets[doc + 1];
      for (var i = start; i < end; i++) {
        if (authorIds.contains(metaText.authorIdsPool[i])) return true;
      }
      return false;
    }
    final shardIdx = state._shardIndex(doc);
    final shard = state.metaShards[shardIdx];
    final local = state._localIndex(doc, shardIdx);
    final start = shard.authorIdsOffsets[local] >> 1;
    final end = shard.authorIdsOffsets[local + 1] >> 1;
    for (var i = start; i < end; i++) {
      if (authorIds.contains(shard.authorIdsPool[i])) return true;
    }
    return false;
  }

  static List<_PostingSource> _collectPostingSources(
    ZmhSearchIndexState state,
    List<String> grams,
  ) {
    final sources = <_PostingSource>[];
    final dict = state.dict;
    final shardCount = state.indexShards.length;
    final authorIndex = dict == null ? _ensureAuthorSearchIndex(state) : null;

    for (final gram in grams) {
      final key = encodeTwoGram(gram);
      if (key == null) continue;
      var singleDocId = -1;
      Uint8List? postings;
      var offset = 0;
      var length = 0;
      var estDf = 0;

      if (dict != null) {
        final idx = binarySearchKey(dict.keys, key);
        if (idx >= 0) {
          final shardId = dict.shardIds[idx];
          postings = state.indexCache[shardId];
          if (postings == null) {
            throw StateError('索引分片尚未加载: $shardId');
          }
          offset = dict.offsets[idx];
          length = dict.lengths[idx];
          estDf += dict.dfs[idx];
        }
      } else {
        final shardId = shardForTokenKey(key, shardCount);
        final shard = state.shardCache[shardId];
        if (shard == null) {
          throw StateError('索引分片尚未加载: $shardId');
        }
        final multiIdx = binarySearchKey(shard.multiKeys, key);
        if (multiIdx >= 0) {
          postings = shard.postings;
          offset = shard.multiOffsets[multiIdx];
          length = shard.multiLengths[multiIdx];
          estDf += length;
        } else {
          final singleIdx = binarySearchKey(shard.singleKeys, key);
          if (singleIdx >= 0) {
            singleDocId = shard.singleDocs[singleIdx];
            estDf += 1;
          }
        }
      }

      final deltaDocs = state.deltaPostings[key];
      if (deltaDocs != null) {
        estDf += deltaDocs.length;
      }

      List<int>? authorSlots;
      if (authorIndex != null) {
        final slots = authorIndex.authorNgramMap[key];
        if (slots != null && slots.isNotEmpty) {
          authorSlots = slots;
          for (final slot in slots) {
            estDf += authorIndex.authorDocOffsets[slot + 1] -
                authorIndex.authorDocOffsets[slot];
          }
        }
      }

      if (singleDocId >= 0 ||
          (postings != null && length > 0) ||
          (deltaDocs != null && deltaDocs.isNotEmpty) ||
          authorSlots != null) {
        sources.add(
          _PostingSource(
            singleDocId: singleDocId,
            postings: postings,
            offset: offset,
            length: length,
            deltaDocs: deltaDocs,
            authorSlots: authorSlots,
            estDf: estDf,
          ),
        );
      }
    }

    sources.sort((a, b) => a.estDf.compareTo(b.estDf));
    return sources;
  }

  static int _nextTokenStamp(ZmhSearchIndexState state) {
    var stamp = (state._tokenStamp + 1) & 0xFFFFFFFF;
    if (stamp == 0) {
      state._docTokenSeen.fillRange(0, state._docTokenSeen.length, 0);
      stamp = 1;
    }
    state._tokenStamp = stamp;
    return stamp;
  }

  static int _nextExcludeStamp(ZmhSearchIndexState state) {
    var stamp = (state._excludeStamp + 1) & 0xFFFFFFFF;
    if (stamp == 0) {
      state._excludeStamps.fillRange(0, state._excludeStamps.length, 0);
      stamp = 1;
    }
    state._excludeStamp = stamp;
    return stamp;
  }

  static void _accumulatePostings(
    ZmhSearchIndexState state,
    List<_PostingSource> sources,
    int threshold,
    List<int> touched,
    int excludeStamp,
  ) {
    final counts = state._counts;
    final overridden = state.overriddenBase;
    final excludeStamps = state._excludeStamps;
    final docTokenSeen = state._docTokenSeen;
    final authorIndex = state._authorSearchIndex;
    final sourceCount = sources.length;
    final seedCount = sourceCount - threshold + 1;

    for (var i = 0; i < sourceCount; i++) {
      final src = sources[i];
      final canSeed = i < seedCount;
      final minExisting = canSeed ? 0 : (threshold - 1 - (sourceCount - 1 - i));
      final dedup = src.authorSlots != null;
      final stamp = dedup ? _nextTokenStamp(state) : 0;

      if (src.singleDocId >= 0) {
        final doc = src.singleDocId;
        if ((overridden == null || doc >= state.baseCount || overridden[doc] != 1) &&
            (excludeStamp == 0 || excludeStamps[doc] != excludeStamp) &&
            (!dedup || docTokenSeen[doc] != stamp)) {
          if (dedup) docTokenSeen[doc] = stamp;
          final c = counts[doc];
          if (canSeed) {
            if (c == 0) touched.add(doc);
            counts[doc] = c + 1;
          } else if (c >= minExisting) {
            counts[doc] = c + 1;
          }
        }
      } else if (src.postings != null && src.length > 0) {
        final buf = src.postings!;
        var pos = src.offset;
        final end = pos + src.length;
        var doc = -1;
        while (pos < end) {
          var b = buf[pos++];
          var delta = b & 0x7F;
          if (b >= 128) {
            var shift = 7;
            while (true) {
              b = buf[pos++];
              delta |= (b & 0x7F) << shift;
              if (b < 128) break;
              shift += 7;
            }
          }
          doc += delta;
          if (overridden != null && doc < state.baseCount && overridden[doc] == 1) {
            continue;
          }
          if (excludeStamp != 0 && excludeStamps[doc] == excludeStamp) continue;
          if (dedup) {
            if (docTokenSeen[doc] == stamp) continue;
            docTokenSeen[doc] = stamp;
          }
          final c = counts[doc];
          if (canSeed) {
            if (c == 0) touched.add(doc);
            counts[doc] = c + 1;
          } else if (c >= minExisting) {
            counts[doc] = c + 1;
          }
        }
      }

      final deltaDocs = src.deltaDocs;
      if (deltaDocs != null) {
        for (final doc in deltaDocs) {
          if (excludeStamp != 0 && excludeStamps[doc] == excludeStamp) continue;
          if (dedup) {
            if (docTokenSeen[doc] == stamp) continue;
            docTokenSeen[doc] = stamp;
          }
          final c = counts[doc];
          if (canSeed) {
            if (c == 0) touched.add(doc);
            counts[doc] = c + 1;
          } else if (c >= minExisting) {
            counts[doc] = c + 1;
          }
        }
      }

      final authorSlots = src.authorSlots;
      if (authorSlots != null && authorIndex != null) {
        final offsets = authorIndex.authorDocOffsets;
        final docIds = authorIndex.authorDocIds;
        for (final slot in authorSlots) {
          final start = offsets[slot];
          final end = offsets[slot + 1];
          for (var p = start; p < end; p++) {
            final doc = docIds[p];
            if (excludeStamp != 0 && excludeStamps[doc] == excludeStamp) {
              continue;
            }
            if (docTokenSeen[doc] == stamp) continue;
            docTokenSeen[doc] = stamp;
            final c = counts[doc];
            if (canSeed) {
              if (c == 0) touched.add(doc);
              counts[doc] = c + 1;
            } else if (c >= minExisting) {
              counts[doc] = c + 1;
            }
          }
        }
      }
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

  static List<String> _decodeLegacyAuthors(
    ZmhMetaShard shard,
    int localDoc,
    ZmhSearchIndexState state,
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
      final name = state.lookupAuthorName(shard.authorIdsPool[i]);
      if (name.isNotEmpty) {
        authors.add(name);
      }
    }
    return authors;
  }

  static List<String> _decodeDocAuthors(ZmhSearchIndexState state, int doc) {
    if (doc >= state.baseCount) {
      final ids = state.deltaDocs[doc - state.baseCount].authorIds;
      final authors = <String>[];
      for (final aid in ids) {
        final name = state.lookupAuthorName(aid);
        if (name.isNotEmpty) authors.add(name);
      }
      return authors;
    }
    final metaText = state.metaText;
    if (metaText != null) {
      final start = metaText.authorIdsOffsets[doc];
      final end = metaText.authorIdsOffsets[doc + 1];
      if (end <= start) return const [];
      final authors = <String>[];
      for (var i = start; i < end; i++) {
        final name = state.lookupAuthorName(metaText.authorIdsPool[i]);
        if (name.isNotEmpty) authors.add(name);
      }
      return authors;
    }
    final shardIdx = state._shardIndex(doc);
    final shard = state.metaShards[shardIdx];
    final local = state._localIndex(doc, shardIdx);
    return _decodeLegacyAuthors(shard, local, state);
  }

  static ({String title, String aliasesText}) _decodeDocTitleAliases(
    ZmhSearchIndexState state,
    int doc,
  ) {
    if (doc >= state.baseCount) {
      final d = state.deltaDocs[doc - state.baseCount];
      return (title: d.title, aliasesText: d.aliasesText);
    }
    final metaText = state.metaText;
    if (metaText != null) {
      return (
        title: decodeNulSlice(
          metaText.titlesPool,
          metaText.titlesOffsets,
          doc,
        ),
        aliasesText: decodeNulSlice(
          metaText.aliasesPool,
          metaText.aliasesOffsets,
          doc,
        ),
      );
    }
    final shardIdx = state._shardIndex(doc);
    final shard = state.metaShards[shardIdx];
    final local = state._localIndex(doc, shardIdx);
    return (
      title: decodeSlice(shard.titlesPool, shard.titlesOffsets, local),
      aliasesText: decodeSlice(shard.aliasesPool, shard.aliasesOffsets, local),
    );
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
    final comicId = state.metaIds[doc];

    final String title;
    final String cover;
    final List<String> authors;

    if (doc >= state.baseCount) {
      final deltaDoc = state.deltaDocs[doc - state.baseCount];
      title = deltaDoc.title;
      cover = deltaDoc.cover;
      authors = _decodeDocAuthors(state, doc);
    } else if (state.metaText != null) {
      final metaText = state.metaText!;
      title = decodeNulSlice(metaText.titlesPool, metaText.titlesOffsets, doc);
      authors = _decodeDocAuthors(state, doc);
      final overrideCover = state.coverOverrides?[comicId];
      if (overrideCover != null) {
        cover = overrideCover;
      } else {
        final shardId = state._coverShardIndex(doc);
        final local = state._coverLocalIndex(doc, shardId);
        final shardCovers = state.metaCoverCache[shardId];
        cover = (shardCovers != null && local >= 0 && local < shardCovers.length)
            ? shardCovers[local]
            : '';
      }
    } else {
      final shardIdx = state._shardIndex(doc);
      final shard = state.metaShards[shardIdx];
      final local = state._localIndex(doc, shardIdx);
      title = decodeSlice(shard.titlesPool, shard.titlesOffsets, local);
      final overrideCover = state.coverOverrides?[comicId];
      if (overrideCover != null) {
        cover = overrideCover;
      } else {
        final coverPath =
            decodeSlice(shard.coverPathsPool, shard.coverPathsOffsets, local);
        final baseId = shard.coverBaseIds[local];
        final coverBase = baseId == 0
            ? ''
            : decodeSlice(shard.coverBasePool, shard.coverBaseOffsets, baseId);
        cover = coverBase.isNotEmpty ? '$coverBase$coverPath' : coverPath;
      }
      authors = _decodeLegacyAuthors(shard, local, state);
    }

    final comicTags = _decodeTags(state, doc);

    return SearchComicItem(
      comicId: comicId,
      title: title,
      cover: cover,
      author: authors.join(' / '),
      lastChapterName: 'ID: $comicId',
      tags: comicTags.map((e) => e.name).join(' / '),
      needLogin: needLogin,
      isHidden: isHidden,
      isLocked: isLocked,
      isHideChapter: isHideChapter,
    );
  }

  static int _buildExcludeStamp(
    ZmhSearchIndexState state,
    List<String> excludeTerms,
  ) {
    final stamp = _nextExcludeStamp(state);
    final excludeStamps = state._excludeStamps;
    final counts = state._counts;
    final touched = <int>[];
    for (final term in excludeTerms) {
      final grams = buildNgrams(term, state.ngramN);
      if (grams.isEmpty) continue;
      final sources = _collectPostingSources(state, grams);
      if (sources.isEmpty) continue;
      final threshold = math.min(
        math.max(1, (grams.length * 0.6).ceil()),
        sources.length,
      );
      _accumulatePostings(state, sources, threshold, touched, stamp);
      for (final doc in touched) {
        if (counts[doc] >= threshold) {
          excludeStamps[doc] = stamp;
        }
        counts[doc] = 0;
      }
      touched.clear();
    }
    return stamp;
  }

  static void _resetTouched(ZmhSearchIndexState state) {
    for (final doc in state._touched) {
      state._counts[doc] = 0;
      state._scores[doc] = 0;
    }
    state._touched.clear();
  }

  static List<int> _scanDocsOrderedById(
    ZmhSearchIndexState state, {
    required bool ascending,
    required bool Function(int doc) predicate,
  }) {
    final matched = <int>[];
    final baseCount = state.baseCount;
    final deltaCount = state.deltaDocs.length;
    final overridden = state.overriddenBase;
    final ids = state.metaIds;

    if (deltaCount == 0) {
      if (ascending) {
        for (var doc = 0; doc < baseCount; doc++) {
          if (overridden != null && overridden[doc] == 1) continue;
          if (predicate(doc)) matched.add(doc);
        }
      } else {
        for (var doc = baseCount - 1; doc >= 0; doc--) {
          if (overridden != null && overridden[doc] == 1) continue;
          if (predicate(doc)) matched.add(doc);
        }
      }
      return matched;
    }

    if (ascending) {
      var i = 0;
      var j = 0;
      while (i < baseCount && j < deltaCount) {
        if (overridden != null && overridden[i] == 1) {
          i++;
          continue;
        }
        final deltaSlot = baseCount + j;
        if (ids[i] <= ids[deltaSlot]) {
          if (predicate(i)) matched.add(i);
          i++;
        } else {
          if (predicate(deltaSlot)) matched.add(deltaSlot);
          j++;
        }
      }
      while (i < baseCount) {
        if (overridden == null || overridden[i] != 1) {
          if (predicate(i)) matched.add(i);
        }
        i++;
      }
      while (j < deltaCount) {
        final deltaSlot = baseCount + j;
        if (predicate(deltaSlot)) matched.add(deltaSlot);
        j++;
      }
    } else {
      var i = baseCount - 1;
      var j = deltaCount - 1;
      while (i >= 0 && j >= 0) {
        if (overridden != null && overridden[i] == 1) {
          i--;
          continue;
        }
        final deltaSlot = baseCount + j;
        if (ids[i] >= ids[deltaSlot]) {
          if (predicate(i)) matched.add(i);
          i--;
        } else {
          if (predicate(deltaSlot)) matched.add(deltaSlot);
          j--;
        }
      }
      while (i >= 0) {
        if (overridden == null || overridden[i] != 1) {
          if (predicate(i)) matched.add(i);
        }
        i--;
      }
      while (j >= 0) {
        final deltaSlot = baseCount + j;
        if (predicate(deltaSlot)) matched.add(deltaSlot);
        j--;
      }
    }
    return matched;
  }

  static List<int> searchDocIdsInState(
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

    List<int> slice(Int32List docs) {
      if (start >= docs.length) return const [];
      final end = math.min(docs.length, start + safeSize);
      return [for (var i = start; i < end; i++) docs[i]];
    }

    if (state._cachedQueryKey == cacheKey && state._cachedDocIds != null) {
      return slice(state._cachedDocIds!);
    }

    final excludeStamp =
        exclude.isNotEmpty ? _buildExcludeStamp(state, exclude) : 0;
    final excludeStamps = state._excludeStamps;

    // 1. 仅标签筛选、排除词或单字短词检索
    if (include.isEmpty) {
      if (requiredMasks.isEmpty && exclude.isEmpty && shortInclude.isEmpty) {
        state._cachedQueryKey = cacheKey;
        state._cachedDocIds = Int32List(0);
        return const [];
      }

      final matched = _scanDocsOrderedById(
        state,
        ascending: sort == 'id_asc',
        predicate: (doc) {
          if (excludeStamp != 0 && excludeStamps[doc] == excludeStamp) {
            return false;
          }
          if (!_matchesTagMasks(state, doc, requiredMasks)) return false;
          if (shortInclude.isNotEmpty &&
              !_matchesAllTermsInMetadata(state, doc, shortInclude)) {
            return false;
          }
          return true;
        },
      );
      final docIds = Int32List.fromList(matched);
      state._cachedQueryKey = cacheKey;
      state._cachedDocIds = docIds;
      return slice(docIds);
    }

    // 2. 多词检索
    if (include.length > 1) {
      final candidates = <int>[];
      final localTouched = <int>[];
      final counts = state._counts;
      final scores = state._scores;

      for (final term in include) {
        final grams = buildNgrams(term, state.ngramN);
        if (grams.isEmpty) continue;
        final sources = _collectPostingSources(state, grams);
        if (sources.isEmpty) continue;
        final threshold = math.min(
          math.max(1, (grams.length * 0.6).ceil()),
          sources.length,
        );
        _accumulatePostings(state, sources, threshold, localTouched, excludeStamp);
        for (final doc in localTouched) {
          final c = counts[doc];
          counts[doc] = 0;
          if (c < threshold || !_matchesTagMasks(state, doc, requiredMasks)) {
            continue;
          }
          final prev = scores[doc];
          if (prev == 0) candidates.add(doc);
          scores[doc] = sort == 'relevance' ? (prev + c / grams.length) : 1.0;
        }
        localTouched.clear();
      }

      if (shortInclude.isNotEmpty) {
        candidates.retainWhere(
          (doc) => _matchesAllTermsInMetadata(state, doc, shortInclude),
        );
      }

      if (candidates.isEmpty) {
        state._cachedQueryKey = cacheKey;
        state._cachedDocIds = Int32List(0);
        return const [];
      }

      if (sort == 'relevance') {
        final authorSets =
            include.map((t) => _findMatchingAuthorIds(state, t)).toList();
        for (final doc in candidates) {
          final meta = _decodeDocTitleAliases(state, doc);
          final titleNorm = normalizeQuery(meta.title);
          final aliasNorm = normalizeQuery(meta.aliasesText);
          String? authorsNorm;
          var score = scores[doc];
          for (var i = 0; i < include.length; i++) {
            final term = include[i];
            if (titleNorm.contains(term)) score += 1.4;
            if (aliasNorm.contains(term)) score += 0.6;
            final authorSet = authorSets[i];
            if (authorSet != null) {
              if (_docHasAnyAuthor(state, doc, authorSet)) score += 0.4;
            } else {
              authorsNorm ??= normalizeQuery(
                _decodeDocAuthors(state, doc).join(state.metaSep),
              );
              if (authorsNorm.contains(term)) score += 0.4;
            }
          }
          scores[doc] = score;
        }
        candidates.sort((a, b) {
          final cmp = scores[b].compareTo(scores[a]);
          if (cmp != 0) return cmp;
          return state.metaIds[b].compareTo(state.metaIds[a]);
        });
      } else {
        candidates.sort((a, b) => sort == 'id_asc'
            ? state.metaIds[a].compareTo(state.metaIds[b])
            : state.metaIds[b].compareTo(state.metaIds[a]));
      }

      final docIds = Int32List.fromList(candidates);
      for (final doc in candidates) {
        scores[doc] = 0;
      }
      state._cachedQueryKey = cacheKey;
      state._cachedDocIds = docIds;
      return slice(docIds);
    }

    // 3. 单词检索
    final term = include.first;
    final grams = buildNgrams(term, state.ngramN);
    final sources = _collectPostingSources(state, grams);
    if (sources.isEmpty) {
      state._cachedQueryKey = cacheKey;
      state._cachedDocIds = Int32List(0);
      return const [];
    }

    final threshold = math.min(
      math.max(1, (grams.length * 0.6).ceil()),
      sources.length,
    );
    _accumulatePostings(state, sources, threshold, state._touched, excludeStamp);

    final counts = state._counts;
    final scores = state._scores;

    if (sort == 'id_desc' || sort == 'id_asc') {
      final matched = <int>[];
      for (final doc in state._touched) {
        if (counts[doc] < threshold) continue;
        if (!_matchesTagMasks(state, doc, requiredMasks)) continue;
        if (shortInclude.isNotEmpty &&
            !_matchesAllTermsInMetadata(state, doc, shortInclude)) {
          continue;
        }
        matched.add(doc);
      }
      matched.sort((a, b) => sort == 'id_asc'
          ? state.metaIds[a].compareTo(state.metaIds[b])
          : state.metaIds[b].compareTo(state.metaIds[a]));
      _resetTouched(state);
      final docIds = Int32List.fromList(matched);
      state._cachedQueryKey = cacheKey;
      state._cachedDocIds = docIds;
      return slice(docIds);
    }

    final authorSet = _findMatchingAuthorIds(state, term);
    final ranked = <int>[];
    for (final doc in state._touched) {
      final count = counts[doc];
      if (count < threshold) continue;
      if (!_matchesTagMasks(state, doc, requiredMasks)) continue;
      if (shortInclude.isNotEmpty &&
          !_matchesAllTermsInMetadata(state, doc, shortInclude)) {
        continue;
      }
      var score = count / grams.length;
      final meta = _decodeDocTitleAliases(state, doc);
      if (normalizeQuery(meta.title).contains(term)) score += 1.4;
      if (normalizeQuery(meta.aliasesText).contains(term)) score += 0.6;
      if (authorSet != null) {
        if (_docHasAnyAuthor(state, doc, authorSet)) score += 0.4;
      } else {
        final authorsNorm = normalizeQuery(
          _decodeDocAuthors(state, doc).join(state.metaSep),
        );
        if (authorsNorm.contains(term)) score += 0.4;
      }
      scores[doc] = score;
      ranked.add(doc);
    }

    ranked.sort((a, b) {
      final cmp = scores[b].compareTo(scores[a]);
      if (cmp != 0) return cmp;
      return state.metaIds[b].compareTo(state.metaIds[a]);
    });

    _resetTouched(state);
    final docIds = Int32List.fromList(ranked);
    state._cachedQueryKey = cacheKey;
    state._cachedDocIds = docIds;
    return slice(docIds);
  }

  static List<SearchComicItem> searchInState(
    ZmhSearchIndexState state, {
    required String keyword,
    Set<int> selectedTagBits = const {},
    int page = 1,
    int pageSize = 20,
    String sort = 'relevance',
  }) {
    final docIds = searchDocIdsInState(
      state,
      keyword: keyword,
      selectedTagBits: selectedTagBits,
      page: page,
      pageSize: pageSize,
      sort: sort,
    );
    return [
      for (final doc in docIds) buildSearchItem(state, doc),
    ];
  }

  static bool _matchesAllTermsInMetadata(
    ZmhSearchIndexState state,
    int doc,
    List<String> terms,
  ) {
    final meta = _decodeDocTitleAliases(state, doc);
    final titleNorm = normalizeQuery(meta.title);
    final aliasNorm = normalizeQuery(meta.aliasesText);
    final authorsNorm = normalizeQuery(
      _decodeDocAuthors(state, doc).join(state.metaSep),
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
