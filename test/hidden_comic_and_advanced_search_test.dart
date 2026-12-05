import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zai_m3e/models/comic/category_filter_model.dart';
import 'package:zai_m3e/models/comic/chapter_info.dart';
import 'package:zai_m3e/models/comic/detail_info.dart';
import 'package:zai_m3e/models/novel/detail_model.dart';
import 'package:zai_m3e/requests/comic_request.dart';
import 'package:zai_m3e/services/comic_download_service.dart';
import 'package:zai_m3e/services/novel_download_service.dart';
import 'package:zai_m3e/services/zmh_search_index_service.dart';

void _appendAlign4(BytesBuilder builder) {
  final mod = builder.length % 4;
  if (mod != 0) {
    builder.add(Uint8List(4 - mod));
  }
}

void _appendU16(BytesBuilder builder, int value) {
  final bd = ByteData(2)..setUint16(0, value, Endian.little);
  builder.add(bd.buffer.asUint8List());
}

void _appendU32(BytesBuilder builder, int value) {
  final bd = ByteData(4)..setUint32(0, value, Endian.little);
  builder.add(bd.buffer.asUint8List());
}

void _appendVarint(BytesBuilder builder, int value) {
  var v = value;
  while (true) {
    if ((v & ~0x7F) == 0) {
      builder.addByte(v);
      return;
    }
    builder.addByte((v & 0x7F) | 0x80);
    v >>>= 7;
  }
}

void _appendStringPool(BytesBuilder builder, List<String> strings) {
  final encoded = strings.map(utf8.encode).toList();
  var offset = 0;
  _appendU32(builder, 0);
  for (final bytes in encoded) {
    offset += bytes.length;
    _appendU32(builder, offset);
  }
  for (final bytes in encoded) {
    builder.add(bytes);
  }
  _appendAlign4(builder);
}

Uint8List _buildAuthorsDict(List<(int id, String name)> authors) {
  final b = BytesBuilder();
  b.add(utf8.encode('ZMHa'));
  _appendU16(b, 1); // version
  _appendU16(b, 0); // reserved
  _appendU32(b, authors.length);
  _appendU32(b, 0); // reserved
  for (final a in authors) {
    _appendU16(b, a.$1);
  }
  _appendAlign4(b);
  _appendStringPool(b, authors.map((a) => a.$2).toList());
  return b.toBytes();
}

Uint8List _buildMetaShard({
  required List<int> ids,
  required List<int> tagWords,
  required List<int> flags,
  required List<String> titles,
  required List<String> coverBases,
  required List<int> coverBaseIds,
  required List<String> coverPaths,
  required List<List<int>> authorIdsPerDoc,
  required List<String> aliases,
}) {
  final b = BytesBuilder();
  b.add(utf8.encode('ZMHm'));
  _appendU16(b, 5); // version 5
  _appendU16(b, 32); // sep ' '
  _appendU32(b, ids.length);
  _appendU32(b, 1); // tagWordCount = 1
  _appendU32(b, coverBases.length);

  var prev = 0;
  for (final id in ids) {
    _appendVarint(b, id - prev);
    prev = id;
  }
  _appendAlign4(b);

  for (final word in tagWords) {
    _appendU32(b, word);
  }

  for (final f in flags) {
    b.addByte(f);
  }
  _appendAlign4(b);

  _appendStringPool(b, titles);
  _appendStringPool(b, coverBases);

  for (final id in coverBaseIds) {
    b.addByte(id);
  }
  _appendAlign4(b);

  _appendStringPool(b, coverPaths);

  var authorByteOffset = 0;
  _appendU32(b, 0);
  for (final list in authorIdsPerDoc) {
    authorByteOffset += list.length * 2;
    _appendU32(b, authorByteOffset);
  }
  for (final list in authorIdsPerDoc) {
    for (final aid in list) {
      _appendU16(b, aid);
    }
  }
  _appendAlign4(b);

  _appendStringPool(b, aliases);
  return b.toBytes();
}

({Uint8List dictBytes, Uint8List indexShardBytes}) _buildNgramDictAndShard(
  Map<String, List<int>> postingsByGram,
) {
  final entries = postingsByGram.entries.map((e) {
    final key = ZmhSearchIndexService.encodeTwoGram(e.key)!;
    final sortedDocs = [...e.value]..sort();
    return (key: key, docs: sortedDocs);
  }).toList()
    ..sort((a, b) => a.key.compareTo(b.key));

  final indexBuilder = BytesBuilder();
  final offsets = <int>[];
  final lengths = <int>[];
  final dfs = <int>[];

  for (final entry in entries) {
    final start = indexBuilder.length;
    var prev = -1;
    for (final doc in entry.docs) {
      _appendVarint(indexBuilder, doc - prev);
      prev = doc;
    }
    offsets.add(start);
    lengths.add(indexBuilder.length - start);
    dfs.add(entry.docs.length);
  }

  final dictBuilder = BytesBuilder();
  dictBuilder.add(utf8.encode('ZMHd'));
  _appendU16(dictBuilder, 3); // version 3
  _appendU16(dictBuilder, 2); // n = 2
  _appendU32(dictBuilder, entries.length);
  _appendU32(dictBuilder, 0);

  for (final e in entries) {
    _appendU32(dictBuilder, e.key);
  }
  for (var i = 0; i < entries.length; i++) {
    dictBuilder.addByte(0); // shardId 0
  }
  _appendAlign4(dictBuilder);
  for (final off in offsets) {
    _appendU32(dictBuilder, off);
  }
  for (final len in lengths) {
    _appendU16(dictBuilder, len);
  }
  for (final df in dfs) {
    _appendU16(dictBuilder, df);
  }

  return (
    dictBytes: dictBuilder.toBytes(),
    indexShardBytes: indexBuilder.toBytes(),
  );
}

void main() {
  group('Web comic2 model parsing', () {
    test('ComicDetailInfo.fromWebComic2 parses chapters, tags, and authors', () {
      final info = ComicDetailInfo.fromWebComic2({
        'id': 44897,
        'title': '爱与诅咒',
        'comicPy': 'aiyuzuzhou',
        'cover': 'https://images.zaimanhua.com/webpic/11/180712ayzz.jpg',
        'description': '测试简介',
        'lastUpdateTime': 1597853056,
        'lastUpdateChapterName': '第15话',
        'lastUpdateChapterId': 105970,
        'statusTagList': [
          {'tagId': 2310, 'tagName': '已完结'},
        ],
        'authorsTagList': [
          {'tagId': 6315, 'tagName': 'ふみふみこ'},
        ],
        'themeTagList': [
          {'tagId': 14, 'tagName': '惊悚'},
          {'tagId': 16, 'tagName': '其他'},
        ],
        'chapterList': [
          {
            'title': '连载',
            'data': [
              {
                'chapter_id': 78623,
                'chapter_title': '第01话',
                'updatetime': 1590000000,
                'filesize': 1024,
                'chapter_order': 10,
                'is_fee': false,
              },
              {
                'chapter_id': 105970,
                'chapter_title': '第15话',
                'updatetime': 1597853056,
                'filesize': 2048,
                'chapter_order': 150,
                'is_fee': false,
              },
            ],
          },
        ],
      });

      expect(info.id, 44897);
      expect(info.title, '爱与诅咒');
      expect(info.comicPy, 'aiyuzuzhou');
      expect(info.authors.map((e) => e.tagName), ['ふみふみこ']);
      expect(info.types.map((e) => e.tagName), ['惊悚', '其他']);
      expect(info.status.map((e) => e.tagName), ['已完结']);
      expect(info.volumes.length, 1);
      expect(info.volumes.first.title, '连载');
      expect(info.volumes.first.chapters.length, 2);
      expect(info.volumes.first.chapters.first.chapterId, 105970);
      expect(info.volumes.first.chapters.last.chapterId, 78623);
    });

    test('ComicChapterDetail.fromWebComic2 handles null page_url_hd and picnum 0', () {
      final detail = ComicChapterDetail.fromWebComic2({
        'chapter_id': 78623,
        'comic_id': 44897,
        'title': '第01话',
        'chapter_order': 10,
        'direction': 1,
        'page_url': [
          'https://images.zaimanhua.com/p0.jpg',
          'https://images.zaimanhua.com/p1.jpg',
        ],
        'picnum': 0,
        'page_url_hd': null,
      }, true);

      expect(detail.chapterId, 78623);
      expect(detail.comicId, 44897);
      expect(detail.chapterTitle, '第01话');
      expect(detail.pageUrls.length, 2);
      expect(detail.picnum, 2);
    });
  });

  group('ZmhSearchIndexService binary parsing & search', () {
    late ZmhSearchIndexState state;

    setUp(() {
      const tags = [
        ZmhSearchTag(tagId: 14, name: '惊悚', bit: 0, count: 2),
        ZmhSearchTag(tagId: 16, name: '其他', bit: 1, count: 1),
        ZmhSearchTag(tagId: 99, name: '冒险', bit: 2, count: 1),
      ];

      final authorsBytes = _buildAuthorsDict([
        (1, 'ふみふみこ'),
        (2, '测试作者'),
      ]);

      // Doc 0: ID 44897, flags = hidden(1) | needLogin(4) = 5, tags = bit0|bit1 = 3
      // Doc 1: ID 50000, flags = isLock(8), tags = bit0|bit2 = 5
      // Doc 2: ID 60000, flags = 0, tags = bit2 = 4
      final metaBytes = _buildMetaShard(
        ids: [44897, 50000, 60000],
        tagWords: [3, 5, 4],
        flags: [5, 8, 0],
        titles: ['爱与诅咒', '诅咒之馆', '普通冒险'],
        coverBases: ['', 'https://images.zaimanhua.com/'],
        coverBaseIds: [1, 1, 1],
        coverPaths: ['a.jpg', 'b.jpg', 'c.jpg'],
        authorIdsPerDoc: [
          [1],
          [2],
          [2],
        ],
        aliases: ['', '幽灵馆', ''],
      );

      final ngram = _buildNgramDictAndShard({
        '爱与': [0],
        '与诅': [0],
        '诅咒': [0, 1],
        '之馆': [1],
        '普通': [2],
        '通冒': [2],
        '冒险': [2],
      });

      final parsedAuthors = ZmhSearchIndexService.parseAuthorsDict(authorsBytes);
      final parsedDict = ZmhSearchIndexService.parseNgramDict(ngram.dictBytes);
      final parsedMeta = ZmhSearchIndexService.parseMetaShard(metaBytes);

      state = ZmhSearchIndexState.build(
        totalCount: 3,
        metaShardDocs: 4096,
        tags: tags,
        authorsDict: parsedAuthors,
        ngramDict: parsedDict,
        metaShards: [parsedMeta],
        indexShards: const [
          ZmhManifestAsset(path: 'shard0', sha256: 'abc', bytes: 0),
        ],
      );
      state.indexCache[0] = ngram.indexShardBytes;
    });

    test('decodes status flags and metadata accurately', () {
      final results = ZmhSearchIndexService.searchInState(
        state,
        keyword: '爱与诅咒',
      );
      expect(results.length, 1);
      final item = results.first;
      expect(item.comicId, 44897);
      expect(item.title, '爱与诅咒');
      expect(item.cover, 'https://images.zaimanhua.com/a.jpg');
      expect(item.author, 'ふみふみこ');
      expect(item.tags, '惊悚 / 其他');
      expect(item.isHidden, isTrue);
      expect(item.needLogin, isTrue);
      expect(item.isLocked, isFalse);
    });

    test('filters by tag bits without keyword and surfaces locked flag', () {
      final results = ZmhSearchIndexService.searchInState(
        state,
        keyword: '',
        selectedTagBits: {0},
      );
      expect(results.map((e) => e.comicId).toList(), [50000, 44897]);
      expect(results.first.isLocked, isTrue);
      expect(results.first.isHidden, isFalse);
      expect(results.first.needLogin, isFalse);
    });

    test('supports keyword + tag filtering and exclusion', () {
      final filtered = ZmhSearchIndexService.searchInState(
        state,
        keyword: '诅咒',
        selectedTagBits: {1},
      );
      expect(filtered.map((e) => e.comicId).toList(), [44897]);

      final excluded = ZmhSearchIndexService.searchInState(
        state,
        keyword: '诅咒 -之馆',
      );
      expect(excluded.map((e) => e.comicId).toList(), [44897]);
    });

    test('supports single-character query fallback', () {
      final results = ZmhSearchIndexService.searchInState(
        state,
        keyword: '馆',
      );
      expect(results.map((e) => e.comicId).toList(), [50000]);
    });

    test('supports id_desc and id_asc sorting for tag and keyword queries', () {
      final tagAsc = ZmhSearchIndexService.searchInState(
        state,
        keyword: '',
        selectedTagBits: {0},
        sort: 'id_asc',
      );
      expect(tagAsc.map((e) => e.comicId).toList(), [44897, 50000]);

      final tagDesc = ZmhSearchIndexService.searchInState(
        state,
        keyword: '',
        selectedTagBits: {0},
        sort: 'id_desc',
      );
      expect(tagDesc.map((e) => e.comicId).toList(), [50000, 44897]);

      final kwAsc = ZmhSearchIndexService.searchInState(
        state,
        keyword: '诅咒',
        sort: 'id_asc',
      );
      expect(kwAsc.map((e) => e.comicId).toList(), [44897, 50000]);

      final kwDesc = ZmhSearchIndexService.searchInState(
        state,
        keyword: '诅咒',
        sort: 'id_desc',
      );
      expect(kwDesc.map((e) => e.comicId).toList(), [50000, 44897]);
    });
  });

  group('ComicRequest.mergeCategoryFilterItems', () {
    test('prepends 全部漫画, deduplicates API items, and includes missing tags', () {
      final apiItems = [
        ComicCategoryFilterItemModel(tagId: 4, tagName: '冒险'),
        ComicCategoryFilterItemModel(tagId: 5077, tagName: '车万'),
      ];
      final merged = ComicRequest.mergeCategoryFilterItems(
        apiItems,
        extraTags: [(tagId: 99999, tagName: '新标签')],
      );

      expect(merged.first.tagId, 0);
      expect(merged.first.tagName, '全部漫画');
      expect(merged.any((e) => e.tagId == 5 && e.tagName == '欢乐向'), isTrue);
      expect(merged.any((e) => e.tagId == 3243 && e.tagName == 'ゆり'), isTrue);
      expect(merged.any((e) => e.tagId == 99999 && e.tagName == '新标签'), isTrue);
      // Preserves API naming without duplicate tagId 5077 or 4
      expect(merged.where((e) => e.tagId == 5077).length, 1);
      expect(merged.firstWhere((e) => e.tagId == 5077).tagName, '车万');
      expect(merged.where((e) => e.tagId == 4).length, 1);
    });
  });

  group('Offline metadata round-trip serialization', () {
    test('ComicOfflineMetadata round-trips through JSON cleanly', () {
      final detail = ComicDetailInfo(
        id: 44897,
        title: '爱与诅咒',
        cover: 'https://images.zaimanhua.com/cover.jpg',
        description: '离线简介',
        lastUpdatetime: 1597853056,
        isLong: true,
        types: [ComicDetailTag(tagId: 14, tagName: '惊悚')],
        status: [ComicDetailTag(tagId: 2310, tagName: '已完结')],
        authors: [ComicDetailTag(tagId: 6315, tagName: 'ふみふみこ')],
        volumes: const [],
      );
      final meta = ComicOfflineMetadata.fromDetailInfo(detail);
      final restored = ComicOfflineMetadata.fromJson(meta.toJson());

      expect(restored.comicId, 44897);
      expect(restored.title, '爱与诅咒');
      expect(restored.authors, ['ふみふみこ']);
      expect(restored.types, ['惊悚']);
      expect(restored.status, ['已完结']);
      expect(restored.description, '离线简介');
      expect(restored.lastUpdateTime, 1597853056);
      expect(restored.isLongComic, isTrue);
    });

    test('NovelOfflineMetadata round-trips through JSON cleanly', () {
      final detail = NovelDetailDataModel(
        novelId: 1234,
        name: '测试轻小说',
        zone: '日本',
        status: '连载中',
        lastUpdateVolumeName: '第一卷',
        lastUpdateChapterName: '第一章',
        lastUpdateVolumeId: 10,
        lastUpdateChapterId: 20,
        lastUpdateTime: 1700000000,
        cover: 'https://images.zaimanhua.com/novel.jpg',
        hotHits: 100,
        introduction: '小说离线简介',
        types: ['奇幻', '冒险'],
        authors: '作者A/作者B',
        firstLetter: 'C',
        volume: const [],
      );
      final meta = NovelOfflineMetadata.fromDetailModel(detail);
      final restored = NovelOfflineMetadata.fromJson(meta.toJson());

      expect(restored.novelId, 1234);
      expect(restored.title, '测试轻小说');
      expect(restored.authors, ['作者A', '作者B']);
      expect(restored.types, ['奇幻', '冒险']);
      expect(restored.status, '连载中');
      expect(restored.introduction, '小说离线简介');
      expect(restored.lastUpdateTime, 1700000000);
    });
  });
}
