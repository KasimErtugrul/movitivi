import 'package:get/get.dart';

import '../../core/controllers/base_controller.dart';
import '../../core/controllers/view_state.dart';
import '../../core/errors/app_exception.dart';
import '../../data/models/media_summary.dart';
import '../../data/models/media_type.dart';
import '../../data/repositories/discovery_repository.dart';

/// "Henüz önerilmemiş içerik bul": az bilinen, daha önce önerilmemiş adayları getirir.
/// Kartları geçtikçe ([dismiss]) liste azalır ve arka planda otomatik doldurulur.
class DiscoveryController extends BaseController {
  DiscoveryController(this._discovery);

  final DiscoveryRepository _discovery;

  final type = MediaType.movie.obs;
  final items = <MediaSummary>[].obs;
  final state = ViewState.loading.obs;
  final isRefilling = false.obs;

  static const _batch = 12;
  static const _refillBelow = 3;
  int _generation = 0;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    final gen = ++_generation;
    state.value = ViewState.loading;
    items.clear();
    try {
      final found = await _discovery.findUnshared(type.value, count: _batch);
      if (gen != _generation) return;
      items.assignAll(found);
      state.value = found.isEmpty ? ViewState.empty : ViewState.success;
    } catch (e) {
      if (gen != _generation) return;
      errorMessage.value = AppException.from(e).message;
      state.value = ViewState.error;
    }
  }

  Future<void> setType(MediaType value) async {
    if (value == type.value) return;
    type.value = value;
    await load();
  }

  /// Kartı geç / öner ekranına gidince listeden çıkar.
  Future<void> dismiss(MediaSummary item) async {
    items.remove(item);
    if (items.isEmpty) {
      await load();
    } else if (items.length < _refillBelow) {
      await _refill();
    }
  }

  /// Öner akışı tamamlandığında diğer controller'lar çağırır.
  void removeShared(MediaType mediaType, int id) {
    items.removeWhere((e) => e.mediaType == mediaType && e.id == id);
  }

  Future<void> _refill() async {
    if (isRefilling.value) return;
    isRefilling.value = true;
    final gen = _generation;
    try {
      final more = await _discovery.findUnshared(type.value, count: _batch);
      if (gen != _generation) return;
      final existing = items.toSet();
      items.addAll(more.where((m) => !existing.contains(m)));
    } catch (_) {
      // Arka plan doldurması: hata kullanıcıya gösterilmez.
    } finally {
      isRefilling.value = false;
    }
  }
}
