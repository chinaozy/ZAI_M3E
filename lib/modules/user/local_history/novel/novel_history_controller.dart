import 'package:zai_m3e/app/controller/base_controller.dart';
import 'package:zai_m3e/models/db/novel_history.dart';
import 'package:zai_m3e/requests/user_request.dart';
import 'package:zai_m3e/services/db_service.dart';

class LocalNovelHistoryController extends BasePageController<NovelHistory> {
  final UserRequest request = UserRequest();

  @override
  Future<List<NovelHistory>> getData(int page, int pageSize) async {
    if (page > 1) {
      return [];
    }

    return DBService.instance.getNovelHistoryList();
  }
}
