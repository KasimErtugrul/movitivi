import 'package:get/get.dart';

import '../../core/controllers/paginated_controller.dart';
import '../../core/controllers/view_state.dart';
import '../../data/models/media_summary.dart';
import '../../data/models/media_type.dart';
import '../../data/repositories/share_repository.dart';
import '../../data/repositories/tmdb_repository.dart';

/// Film / dizi / kişi araması (TMDB search/multi) + "zaten önerilmiş" rozeti için işaretleme.
/// Flutter'ın kendi `SearchController`'ı ile karışmasın diye bu ad seçildi.
class MediaSearchController extends PaginatedController<MediaSummary> {
  MediaSearchController(this._tmdb, this._shares);

  final TmdbRepository _tmdb;
  final ShareRepository _shares;

  /// Arama kutusu: `controller.query.value = text` (400 ms bekleyip arar).
  final query = ''.obs;
  final typeFilter = Rxn<MediaType>();

  /// Sonuçlardan hangileri daha önce önerilmiş ("movie:278" biçiminde).
  final sharedKeys = <String>{}.obs;

  Worker? _debounce;

  static String keyOf(MediaType type, int id) => '${type.value}:$id';
  bool isShared(MediaSummary s) =>
      sharedKeys.contains(keyOf(s.mediaType, s.id));

  /// Tür filtresi uygulanmış sonuçlar (Obx içinde kullan).
  List<MediaSummary> get visible => typeFilter.value == null
      ? items
      : items.where((e) => e.mediaType == typeFilter.value).toList();

  @override
  bool computeHasMore(List<MediaSummary> page) => page.isNotEmpty;

  @override
  Object? idOf(MediaSummary item) => keyOf(item.mediaType, item.id);

  @override
  void onInit() {
    super.onInit();
    state.value = ViewState.empty; // arama yapılana kadar boş
    _debounce = debounce<String>(
      query,
      (_) => refreshList(),
      time: const Duration(milliseconds: 400),
    );
  }

  @override
  void onClose() {
    _debounce?.dispose();
    super.onClose();
  }

  @override
  Future<List<MediaSummary>> fetchPage(int page, int size) async {
    final q = query.value.trim();
    if (q.isEmpty) {
      sharedKeys.clear();
      return const [];
    }
    final results = await _tmdb.searchMulti(
      q,
      page: page + 1,
    ); // TMDB 1'den başlar
    if (page == 0) sharedKeys.clear();
    await _markShared(results);
    return results;
  }

  /// En iyi çaba: hata olursa rozet gösterilmez, arama yine çalışır.
  Future<void> _markShared(List<MediaSummary> results) async {
    for (final type in MediaType.values) {
      final ids = results
          .where((r) => r.mediaType == type)
          .map((r) => r.id)
          .toList();
      if (ids.isEmpty) continue;
      try {
        final taken = await _shares.sharedIds(type, ids);
        sharedKeys.addAll(taken.map((id) => keyOf(type, id)));
      } catch (_) {}
    }
  }

  void setTypeFilter(MediaType? type) => typeFilter.value = type;

  void clear() {
    query.value = '';
    typeFilter.value = null;
  }
}
