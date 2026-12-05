import 'package:zai_m3e/models/comic/chapter_detail_model.dart';
import 'package:zai_m3e/models/comic/chapter_detail_web_model.dart';
import 'package:zai_m3e/models/db/comic_download_info.dart';
import 'package:zai_m3e/services/comic_download_service.dart';

// ignore: depend_on_referenced_packages
import 'package:path/path.dart' as p;

class ComicChapterDetail {
  ComicChapterDetail({
    required this.chapterId,
    required this.comicId,
    required this.chapterOrder,
    required this.direction,
    required this.chapterTitle,
    required this.pageUrls,
    required this.picnum,
    required this.commentCount,
    this.isLocal = false,
  });
  factory ComicChapterDetail.empty() => ComicChapterDetail(
        chapterId: 0,
        comicId: 0,
        chapterOrder: 0,
        direction: 0,
        chapterTitle: "",
        pageUrls: [],
        picnum: 0,
        commentCount: 0,
      );
  factory ComicChapterDetail.fromWebApi(ComicChapterDetailWebModel item) =>
      ComicChapterDetail(
        chapterId: item.id,
        comicId: item.comicId,
        chapterOrder: item.chapterOrder,
        direction: item.direction,
        chapterTitle: item.chapterName,
        pageUrls: item.pageUrl,
        picnum: item.picnum,
        commentCount: item.commentCount,
      );

  factory ComicChapterDetail.fromV4(ComicChapterDetailModel item, bool useHD) =>
      ComicChapterDetail(
        chapterId: item.chapterId.toInt(),
        comicId: item.comicId.toInt(),
        chapterOrder: item.chapterOrder,
        direction: item.direction,
        chapterTitle: item.title,
        pageUrls: useHD
            ? (item.pageUrlHd.isNotEmpty ? item.pageUrlHd : item.pageUrl)
            : (item.pageUrl.isNotEmpty ? item.pageUrl : item.pageUrlHd),
        //pageUrls: item.pageUrlHD.isNotEmpty ? item.pageUrlHD : item.pageUrl,
        picnum: item.picnum,
        commentCount: 0,
      );

  factory ComicChapterDetail.fromDownload(ComicDownloadInfo item) =>
      ComicChapterDetail(
        chapterId: item.chapterId.toInt(),
        comicId: item.comicId.toInt(),
        chapterOrder: item.chapterSort,
        direction: 1,
        chapterTitle: item.chapterName,
        pageUrls: item.files
            .map((e) =>
                p.join(ComicDownloadService.instance.savePath, item.taskId, e))
            .toList(),
        picnum: item.files.length,
        commentCount: 0,
        isLocal: true,
      );

  /// 从网页端 comic2/chapter/detail 接口解析章节图片
  factory ComicChapterDetail.fromWebComic2(
      Map<String, dynamic> chapterInfo, bool useHD) {
    int parseInt(dynamic value, [int fallback = 0]) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse(value?.toString() ?? '') ?? fallback;
    }

    List<String> parseUrls(dynamic raw) {
      if (raw is! List) return const [];
      return raw
          .where((e) => e != null && e.toString().isNotEmpty)
          .map((e) => e.toString())
          .toList();
    }

    final normal = parseUrls(chapterInfo['page_url']);
    final hd = parseUrls(chapterInfo['page_url_hd']);
    final urls =
        useHD ? (hd.isNotEmpty ? hd : normal) : (normal.isNotEmpty ? normal : hd);
    final rawPicnum = parseInt(chapterInfo['picnum']);

    return ComicChapterDetail(
      chapterId: parseInt(chapterInfo['chapter_id'] ?? chapterInfo['chapterId']),
      comicId: parseInt(chapterInfo['comic_id'] ?? chapterInfo['comicId']),
      chapterOrder: parseInt(chapterInfo['chapter_order'] ?? chapterInfo['chapterOrder']),
      direction: parseInt(chapterInfo['direction']),
      chapterTitle: chapterInfo['title']?.toString() ?? '',
      pageUrls: urls,
      picnum: rawPicnum > 0 ? rawPicnum : urls.length,
      commentCount: 0,
    );
  }

  int chapterId;
  int comicId;
  int chapterOrder;
  int direction;
  String chapterTitle;
  List<String> pageUrls;
  int picnum;
  int commentCount;
  bool isLocal;
}
