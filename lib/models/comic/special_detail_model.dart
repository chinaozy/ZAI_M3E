import 'dart:convert';

T? asT<T>(dynamic value) {
  if (value is T) {
    return value;
  }
  return null;
}

class ComicSpecialDetailModel {
  ComicSpecialDetailModel({
    required this.mobileHeaderPic,
    required this.title,
    required this.pageUrl,
    required this.description,
    required this.comics,
    required this.commentAmount,
  });

  factory ComicSpecialDetailModel.fromJson(Map<String, dynamic> json) {
    final List<ComicSpecialComicModel> comics = <ComicSpecialComicModel>[];

    if (json['subject'] is Map) {
      final subject = Map<String, dynamic>.from(json['subject'] as Map);
      final rawComics = json['comicList'];
      if (rawComics is List) {
        for (final dynamic item in rawComics) {
          if (item is Map) {
            comics.add(
              ComicSpecialComicModel.fromJson(
                Map<String, dynamic>.from(item),
              ),
            );
          }
        }
      }
      final bannerCover = asT<String>(subject['bannerCover']) ?? '';
      final cover = asT<String>(subject['cover']) ?? '';
      final subjectId = asT<int>(subject['id']) ?? 0;
      return ComicSpecialDetailModel(
        mobileHeaderPic: bannerCover.isNotEmpty ? bannerCover : cover,
        title: asT<String>(subject['title']) ??
            asT<String>(subject['short_title']) ??
            '',
        pageUrl:
            subjectId > 0 ? 'https://zt.zaimanhua.com/details?id=$subjectId' : '',
        description: asT<String>(subject['summary']) ?? '',
        comics: comics,
        commentAmount: asT<int>(subject['comment_amount']) ??
            asT<int>(json['comment_amount']) ??
            0,
      );
    }

    final rawLegacyComics = json['comics'];
    if (rawLegacyComics is List) {
      for (final dynamic item in rawLegacyComics) {
        if (item is Map) {
          comics.add(
            ComicSpecialComicModel.fromJson(
              Map<String, dynamic>.from(item),
            ),
          );
        }
      }
    }
    return ComicSpecialDetailModel(
      mobileHeaderPic: asT<String>(json['mobile_header_pic']) ?? '',
      title: asT<String>(json['title']) ?? '',
      pageUrl: asT<String>(json['page_url']) ?? '',
      description: asT<String>(json['description']) ?? '',
      comics: comics,
      commentAmount: asT<int>(json['comment_amount']) ?? 0,
    );
  }

  String mobileHeaderPic;
  String title;
  String pageUrl;
  String description;
  List<ComicSpecialComicModel> comics;
  int commentAmount;

  @override
  String toString() {
    return jsonEncode(this);
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'mobile_header_pic': mobileHeaderPic,
        'title': title,
        'page_url': pageUrl,
        'description': description,
        'comics': comics,
        'comment_amount': commentAmount,
      };
}

class ComicSpecialComicModel {
  ComicSpecialComicModel({
    required this.cover,
    required this.recommendBrief,
    required this.recommendReason,
    required this.id,
    required this.name,
    required this.aliasName,
  });

  factory ComicSpecialComicModel.fromJson(Map<String, dynamic> json) =>
      ComicSpecialComicModel(
        cover: asT<String?>(json['cover']) ?? "",
        recommendBrief: asT<String?>(json['recommend_brief']) ?? "",
        recommendReason: asT<String?>(json['recommend_reason']) ?? "",
        id: asT<int>(json['comic_id']) ?? asT<int>(json['id']) ?? 0,
        name: asT<String?>(json['name']) ?? "",
        aliasName: asT<String?>(json['alias_name']) ?? "",
      );

  String cover;
  String recommendBrief;
  String recommendReason;
  int id;
  String name;
  String aliasName;

  @override
  String toString() {
    return jsonEncode(this);
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'cover': cover,
        'recommend_brief': recommendBrief,
        'recommend_reason': recommendReason,
        'id': id,
        'name': name,
        'alias_name': aliasName,
      };
}
