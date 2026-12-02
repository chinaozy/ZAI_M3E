import 'package:zai_m3e/app/controller/base_controller.dart';
import 'package:zai_m3e/models/db/comic_history.dart';
import 'package:zai_m3e/requests/user_request.dart';
import 'package:zai_m3e/services/db_service.dart';

class LocalComicHistoryController extends BasePageController<ComicHistory> {
  final UserRequest request = UserRequest();

  @override
  Future<List<ComicHistory>> getData(int page, int pageSize) async {
    if (page > 1) {
      return [];
    }

    return DBService.instance.getComicHistoryList();
  }
}
