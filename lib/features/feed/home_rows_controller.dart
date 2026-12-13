import 'dart:math';

import 'package:get/get.dart';

import '../../core/controllers/base_controller.dart';
import '../../core/controllers/session_controller.dart';
import '../../data/models/feed_item.dart';
import '../../data/repositories/follow_repository.dart';
import '../../data/repositories/lookup_repository.dart';
import '../../data/repositories/share_repository.dart';

/// Ana sayfanın küratörlü sıraları (kaanintavsiyesi esintili vitrin):
/// Tazeler / Çok Katılınanlar / Çok Yorumlananlar / Takip ettiklerin
/// ve "Modunu seç" mood sırası.
///
/// Sıralar `feed` view'ının kolonları üzerinden sıralanır; her biri
/// bağımsız yüklenir — biri boş olsa (ör. takip yok) diğerleri etkilenmez.
class HomeRowsController extends BaseController {
  HomeRowsController(
    this._shares,
    this._follows,
    this._lookup,
    this._session,
  );

  final ShareRepository _shares;
  // ignore: unused_field
  final FollowRepository _follows;
  final LookupRepository _lookup;
  final SessionController _session;

  static const _rowLimit = 12;

  final taze = <FeedItem>[].obs;
  final topAgreed = <FeedItem>[].obs;
  final topCommented = <FeedItem>[].obs;
  final fromFollowing = <FeedItem>[].obs;

  /// "Modunu seç" çipleri (lookup'tan benzersiz mood etiketleri).
  final moodLabels = <String>[].obs;
  final selectedMood = Rxn<String>();
  final moodRow = <FeedItem>[].obs;
  final moodRowLoading = false.obs;

  /// Sıralar ilk kez yüklendiğinde iskelet/boşluk göstermemek için.
  final ready = false.obs;

  bool _loading = false;
  int _generation = 0;
  Worker? _loginWorker;

  @override
  void onInit() {
    super.onInit();
    load();
    // Giriş / çıkışta takip sırası ve "katıldım" durumları değişir.
    _loginWorker = ever<bool>(_session.loggedIn, (_) => load());
  }

  @override
  void onClose() {
    _loginWorker?.dispose();
    super.onClose();
  }

  /// Tüm sıraları paralel yükler; tek bir sıra hata verse diğerleri gelir.
  Future<void> load() async {
    if (_loading) return;
    _loading = true;
    final gen = ++_generation;
    await _lookup.ensureLoaded();

    // Girişli ve en az birini takip ediyorsa takip sırası da istenir.
    List<String>? followingIds;
    if (_session.loggedIn.value && _session.followingIds.isNotEmpty) {
      followingIds = _session.followingIds.toList();
    }

    final results = await Future.wait<dynamic>([
      _shares.fetchCurated(
        orderBy: 'created_at',
        limit: _rowLimit,
      ),
      _shares.fetchCurated(
        orderBy: 'agreement_count',
        limit: _rowLimit,
      ),
      _shares.fetchCurated(
        orderBy: 'comment_count',
        limit: _rowLimit,
      ),
      if (followingIds != null)
        _shares.fetchCurated(
          orderBy: 'created_at',
          userIds: followingIds,
          limit: _rowLimit,
        )
      else
        Future.value(<FeedItem>[]),
    ]);

    if (gen != _generation) return;
    taze.assignAll(results[0] as List<FeedItem>);
    topAgreed.assignAll(results[1] as List<FeedItem>);
    topCommented.assignAll(results[2] as List<FeedItem>);
    fromFollowing.assignAll(results[3] as List<FeedItem>);
    moodLabels.assignAll(_lookup.moodLabels);
    ready.value = true;
    _loading = false;
  }

  /// "Modunu seç": bir mood etiketi seçilir, ona ait sıra yüklenir.
  Future<void> selectMood(String? label) async {
    if (label == selectedMood.value) {
      // Aynı çipe dokunmak seçimi kaldırır.
      selectedMood.value = null;
      moodRow.clear();
      return;
    }
    selectedMood.value = label;
    if (label == null) {
      moodRow.clear();
      return;
    }
    moodRowLoading.value = true;
    try {
      final found = await _shares.fetchCurated(
        orderBy: 'created_at',
        mood: label,
        limit: _rowLimit,
      );
      if (selectedMood.value != label) return;
      moodRow.assignAll(found);
    } finally {
      moodRowLoading.value = false;
    }
  }

  /// Hero'daki "Rastgele" butonu: yüklenmiş sıralardan rastgele bir paylaşım.
  /// (Kayıt azken bile anlamlı; hiç paylaşım yoksa null döner.)
  FeedItem? randomShare() {
    final seen = <int>{};
    final pool = [
      for (final list in [taze, topAgreed, topCommented, fromFollowing])
        for (final item in list)
          if (seen.add(item.shareId)) item,
    ];
    if (pool.isEmpty) return null;
    return pool[Random().nextInt(pool.length)];
  }
}
