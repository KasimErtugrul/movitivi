import 'package:get/get.dart';

import '../errors/app_exception.dart';
import 'base_controller.dart';
import 'view_state.dart';

/// Sayfalı liste mantığı (akış, arama, yorumlar, listeler...).
///
/// Alt sınıf sadece [fetchPage]'i yazar ve `onInit` içinde [refreshList]'i çağırır.
/// Arayüz: `state` (ViewState), `items`, `isLoadingMore`; liste sonuna gelince
/// `loadMore()`, aşağı çekince `refreshList()` çağrılır.
abstract class PaginatedController<T> extends BaseController {
  final items = <T>[].obs;
  final state = ViewState.loading.obs;
  final isLoadingMore = false.obs;

  int get pageSize => 20;

  /// Offset tabanlı sayfalamada yeni kayıt gelirse aynı öğe iki kez gelebilir.
  /// Benzersiz bir kimlik döndürürsen tekrarlar elenir.
  Object? idOf(T item) => null;

  /// Sonraki sayfa var mı? Varsayılan: sayfa dolu geldiyse var.
  bool computeHasMore(List<T> page) => page.length >= pageSize;

  /// [page] 0'dan başlar.
  Future<List<T>> fetchPage(int page, int size);

  bool _hasMore = true;
  int _page = 0;
  int _generation = 0;

  bool get hasMore => _hasMore;

  /// Listeyi baştan yükler. [silent] true ve liste doluysa yükleniyor ekranı göstermez.
  Future<void> refreshList({bool silent = false}) async {
    final gen = ++_generation;
    if (!silent || items.isEmpty) state.value = ViewState.loading;
    try {
      final first = await fetchPage(0, pageSize);
      if (gen != _generation) return; // daha yeni bir istek başladı
      items.assignAll(first);
      _hasMore = computeHasMore(first);
      _page = 1;
      state.value = items.isEmpty ? ViewState.empty : ViewState.success;
    } catch (e) {
      if (gen != _generation) return;
      if (items.isEmpty) {
        errorMessage.value = AppException.from(e).message;
        state.value = ViewState.error;
      } else {
        handleError(e);
      }
    }
  }

  Future<void> loadMore() async {
    if (isLoadingMore.value || !_hasMore || state.value != ViewState.success) {
      return;
    }
    final gen = _generation;
    isLoadingMore.value = true;
    try {
      final next = await fetchPage(_page, pageSize);
      if (gen != _generation) return;
      items.addAll(_dedupe(next));
      _hasMore = computeHasMore(next);
      _page++;
    } catch (e) {
      handleError(e);
    } finally {
      isLoadingMore.value = false;
    }
  }

  List<T> _dedupe(List<T> next) {
    if (items.isEmpty || idOf(items.first) == null) return next;
    final seen = items.map(idOf).toSet();
    return next.where((e) => !seen.contains(idOf(e))).toList();
  }
}
