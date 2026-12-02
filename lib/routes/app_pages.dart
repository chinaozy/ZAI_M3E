import 'package:material_ui/material_ui.dart';
import 'package:zai_m3e/modules/comic/author_detail/author_detail_page.dart';
import 'package:zai_m3e/modules/comic/category_detail/category_detail_page.dart';
import 'package:zai_m3e/modules/comic/detail/comic_detail_page.dart';
import 'package:zai_m3e/modules/comic/home/comic_home_controller.dart';
import 'package:zai_m3e/modules/comic/reader/comic_reader_controller.dart';
import 'package:zai_m3e/modules/comic/reader/comic_reader_page.dart';
import 'package:zai_m3e/modules/comic/search/comic_search_page.dart';
import 'package:zai_m3e/modules/comic/select_chapter/comic_select_chapter_page.dart';
import 'package:zai_m3e/modules/comic/special_detail/special_detail_page.dart';
import 'package:zai_m3e/modules/common/comment/add_comment_page.dart';
import 'package:zai_m3e/modules/common/comment/comment_page.dart';
import 'package:zai_m3e/modules/common/download/comic/comic_download_page.dart';
import 'package:zai_m3e/modules/common/download/comic/comic_downloaded_detail_page.dart';
import 'package:zai_m3e/modules/common/download/novel/novel_download_page.dart';
import 'package:zai_m3e/modules/common/download/novel/novel_downloaded_detail_page.dart';
import 'package:zai_m3e/modules/common/empty_page.dart';
import 'package:zai_m3e/modules/common/test_subroute_page.dart';
import 'package:zai_m3e/modules/common/webview/webview_page.dart';
import 'package:zai_m3e/modules/index/index_controller.dart';
import 'package:zai_m3e/modules/index/index_page.dart';
import 'package:zai_m3e/modules/news/detail/news_detail_page.dart';
import 'package:zai_m3e/modules/novel/category_detail/novel_category_detail_page.dart';
import 'package:zai_m3e/modules/novel/detail/novel_detail_page.dart';
import 'package:zai_m3e/modules/novel/reader/novel_reader_controller.dart';
import 'package:zai_m3e/modules/novel/reader/novel_reader_page.dart';
import 'package:zai_m3e/modules/novel/search/novel_search_page.dart';
import 'package:zai_m3e/modules/novel/select_chapter/novel_select_chapter_page.dart';
import 'package:zai_m3e/modules/user/center/user_center_page.dart';
import 'package:zai_m3e/modules/user/comment/user_comment_page.dart';
import 'package:zai_m3e/modules/user/history/user_history_page.dart';
import 'package:zai_m3e/modules/user/local_favorite/local_favorite_page.dart';
import 'package:zai_m3e/modules/user/local_history/local_history_page.dart';
import 'package:zai_m3e/modules/user/settings/settings_page.dart';
import 'package:zai_m3e/modules/user/subscribe/user_subscribe_pgae.dart';
import 'package:zai_m3e/modules/user/user_home_controller.dart';
import 'package:zai_m3e/routes/route_path.dart';
import 'package:zai_m3e/services/comic_download_service.dart';
import 'package:zai_m3e/services/novel_download_service.dart';
import 'package:zai_m3e/widgets/predictive_back_widgets.dart';
import 'package:get/get.dart';

class AppPages {
  AppPages._();
  static const kIndex = RoutePath.kIndex;
  static final routes = [
    GetPage(
      name: RoutePath.kIndex,
      page: () => const IndexPage(),
      customTransition: M3EGetCustomTransition(),
      transitionDuration: const Duration(milliseconds: 260),
      bindings: [
        BindingsBuilder.put(
          () => IndexController(),
        ),
        BindingsBuilder.put(
          () => ComicHomeController(),
        ),
        BindingsBuilder.put(
          () => UserHomeController(),
        ),
      ],
    ),
    GetPage(
      name: RoutePath.kComicReader,
      page: () => const ComicReaderPage(),
      customTransition: M3EGetCustomTransition(),
      transitionDuration: const Duration(milliseconds: 260),
      binding: BindingsBuilder.put(
        () => ComicReaderController(
          comicId: Get.arguments["comicId"],
          comicTitle: Get.arguments["comicTitle"],
          comicCover: Get.arguments["comicCover"],
          chapters: Get.arguments["chapters"],
          chapter: Get.arguments["chapter"],
          isLongComic: Get.arguments["isLongComic"] ?? false,
        ),
      ),
    ),
    GetPage(
      name: RoutePath.kNovelReader,
      page: () => const NovelReaderPage(),
      customTransition: M3EGetCustomTransition(),
      transitionDuration: const Duration(milliseconds: 260),
      binding: BindingsBuilder.put(
        () => NovelReaderController(
          novelId: Get.arguments["novelId"],
          novelTitle: Get.arguments["novelTitle"],
          novelCover: Get.arguments["novelCover"],
          chapters: Get.arguments["chapters"],
          chapter: Get.arguments["chapter"],
        ),
      ),
    ),
  ];

  /// 定义子路由
  static Route<dynamic>? generateSubRoute(RouteSettings settings) {
    switch (settings.name) {
      case "/":
        return M3EGetPageRoute(
          settings: settings,
          page: () => const EmptyPage(),
        );
      case RoutePath.kTestSubRoute:
        return M3EGetPageRoute(
          settings: settings,
          page: () => const TestSubRoutePage(),
        );
      case RoutePath.kNewsDetail:
        var parameter = settings.arguments as Map;
        return M3EGetPageRoute(
          settings: settings,
          page: () => NewsDetailPage(
            title: parameter["title"],
            newsUrl: parameter["newsUrl"],
            newsId: parameter["newsId"],
          ),
        );
      case RoutePath.kComment:
        var parameter = settings.arguments as Map;
        return M3EGetPageRoute(
          settings: settings,
          page: () => CommentPage(
            objId: parameter["objId"],
            type: parameter["type"],
          ),
        );
      case RoutePath.kCommentAdd:
        var parameter = settings.arguments as Map;
        return M3EGetPageRoute(
          settings: settings,
          page: () => AddCommentPage(
            objId: parameter["objId"],
            type: parameter["type"],
            replyItem: parameter["replyItem"],
          ),
        );
      case RoutePath.kWebView:
        return M3EGetPageRoute(
          settings: settings,
          page: () => WebViewPage(
            url: settings.arguments.toString(),
          ),
        );
      case RoutePath.kComicCategoryDetail:
        return M3EGetPageRoute(
          settings: settings,
          page: () => CategoryDetailPage(
            settings.arguments as int,
          ),
        );
      case RoutePath.kSpecialDetail:
        return M3EGetPageRoute(
          settings: settings,
          page: () => SpecialDetailPage(
            settings.arguments as int,
          ),
        );
      case RoutePath.kComicAuthorDetail:
        return M3EGetPageRoute(
          settings: settings,
          page: () => ComicAuthorDetailPage(
            settings.arguments as int,
          ),
        );
      case RoutePath.kComicDetail:
        return M3EGetPageRoute(
          settings: settings,
          page: () => ComicDetailPage(
            settings.arguments as int,
          ),
        );
      case RoutePath.kComicSearch:
        return M3EGetPageRoute(
          settings: settings,
          page: () => ComicSearchPage(
            keyword: settings.arguments.toString(),
          ),
        );
      case RoutePath.kNovelSearch:
        return M3EGetPageRoute(
          settings: settings,
          page: () => NovelSearchPage(
            keyword: settings.arguments.toString(),
          ),
        );
      case RoutePath.kNovelCategoryDetail:
        return M3EGetPageRoute(
          settings: settings,
          page: () => NovelCategoryDetailPage(
            settings.arguments as int,
          ),
        );
      case RoutePath.kUserSubscribe:
        return M3EGetPageRoute(
          settings: settings,
          page: () => UserSubscribePage(
            type: settings.arguments as int,
          ),
        );
      case RoutePath.kUserHistory:
        return M3EGetPageRoute(
          settings: settings,
          page: () => UserHistoryPage(
            type: settings.arguments as int,
          ),
        );
      case RoutePath.kLocalHistory:
        return M3EGetPageRoute(
          settings: settings,
          page: () => LocalHistoryPage(
            type: settings.arguments as int,
          ),
        );
      case RoutePath.kSettings:
        return M3EGetPageRoute(
          settings: settings,
          page: () => SettingsPage(
            index: settings.arguments as int,
          ),
        );
      case RoutePath.kNovelDetail:
        return M3EGetPageRoute(
          settings: settings,
          page: () => NovelDetailPage(
            settings.arguments as int,
          ),
        );
      case RoutePath.kComicDownloadSelect:
        return M3EGetPageRoute(
          settings: settings,
          page: () => ComicSelectChapterPage(
            settings.arguments as int,
          ),
        );
      case RoutePath.kComicDownload:
        return M3EGetPageRoute(
          settings: settings,
          page: () => ComicDownloadPage(
            settings.arguments as int,
          ),
        );
      case RoutePath.kComicDownloadDetail:
        return M3EGetPageRoute(
          settings: settings,
          page: () => ComicDownloadedDetailPage(
            settings.arguments as ComicDownloadedItem,
          ),
        );
      case RoutePath.kNovelDownloadSelect:
        return M3EGetPageRoute(
          settings: settings,
          page: () => NovelSelectChapterPage(
            settings.arguments as int,
          ),
        );
      case RoutePath.kNovelDownload:
        return M3EGetPageRoute(
          settings: settings,
          page: () => NovelDownloadPage(
            settings.arguments as int,
          ),
        );
      case RoutePath.kNovelDownloadDetail:
        return M3EGetPageRoute(
          settings: settings,
          page: () => NovelDownloadedDetailPage(
            settings.arguments as NovelDownloadedItem,
          ),
        );
      case RoutePath.kUserComment:
        return M3EGetPageRoute(
          settings: settings,
          page: () => UserCommentPage(
            settings.arguments as int,
          ),
        );
      case RoutePath.kUserCenter:
        return M3EGetPageRoute(
          settings: settings,
          page: () => UserCenterPage(
            settings.arguments as int,
          ),
        );
      case RoutePath.kLocalFavorite:
        return M3EGetPageRoute(
          settings: settings,
          page: () => LocalFavoritePage(),
        );
      default:
        return M3EGetPageRoute(page: () => const EmptyPage());
    }
  }
}
