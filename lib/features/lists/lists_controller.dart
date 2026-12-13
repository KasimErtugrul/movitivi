import 'package:get/get.dart';

import '../../core/controllers/paginated_controller.dart';
import '../../core/controllers/session_controller.dart';
import '../../data/models/lookups.dart';
import '../../data/models/media_summary.dart';
import '../../data/models/media_type.dart';
import '../../data/repositories/list_repository.dart';

/// Favoriler / İzledim / İzleyeceğim listeleri.
/// [userId] verilmezse kendi listen; başkasının listesi sadece o kişi açtıysa dolu gelir.
/// Etiket önerisi: tag = userId ?? 'me'.
class ListsController extends PaginatedController<MediaSummary> {
  ListsController({
    this.userId,
    required ListRepository lists,
    required SessionController session,
  })  : _lists = lists,
        _session = session;

  final String? userId;
  final ListRepository _lists;
  final SessionController _session;

  static String tagFor(String? userId) => userId ?? 'me';

  final listType = ListType.favorite.obs;
  final mediaType = MediaType.movie.obs;

  bool get isOwn => userId == null || _session.isMe(userId);

  @override
  int get pageSize => 30;

  @override
  Object? idOf(MediaSummary item) => '${item.mediaType.value}:${item.id}';

  @override
  void onInit() {
    super.onInit();
    refreshList();
  }

  @override
  Future<List<MediaSummary>> fetchPage(int page, int size) =>
      _lists.fetchList(
        list: listType.value,
        type: mediaType.value,
        userId: userId,
        page: page,
        size: size,
      );

  Future<void> setList(ListType value) async {
    if (value == listType.value) return;
    listType.value = value;
    await refreshList();
  }

  Future<void> setMediaType(MediaType value) async {
    if (value == mediaType.value) return;
    mediaType.value = value;
    await refreshList();
  }

  /// Sadece kendi listende. Hata olursa öğe geri eklenir.
  Future<void> remove(MediaSummary item) async {
    if (!isOwn) return;
    final index = items.indexWhere(
        (e) => e.mediaType == item.mediaType && e.id == item.id);
    if (index < 0) return;
    items.removeAt(index);
    try {
      await _lists.remove(listType.value, item.mediaType, item.id);
    } catch (e) {
      items.insert(index > items.length ? items.length : index, item);
      handleError(e);
    }
  }
}
