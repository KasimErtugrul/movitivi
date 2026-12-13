import 'package:get/get.dart';

import '../../core/controllers/base_controller.dart';
import '../../core/controllers/session_controller.dart';
import '../../core/controllers/view_state.dart';
import '../../core/errors/app_exception.dart';
import '../../data/models/cast_member.dart';
import '../../data/models/feed_item.dart';
import '../../data/models/film.dart';
import '../../data/models/lookups.dart';
import '../../data/models/media_summary.dart';
import '../../data/models/media_type.dart';
import '../../data/models/person.dart';
import '../../data/models/show.dart';
import '../../data/repositories/list_repository.dart';
import '../../data/repositories/share_repository.dart';
import '../../data/repositories/tmdb_repository.dart';

/// Film / dizi / kişi detay sayfası.
///
/// Aynı türde birden çok detay sayfası üst üste açılabildiği için (film -> oyuncu -> film...)
/// controller'ı etiketle (tag) kaydet: `Get.find<MediaDetailController>(tag: MediaDetailController.tagFor(type, id))`.
class MediaDetailController extends BaseController {
  MediaDetailController({
    required this.mediaType,
    required this.itemId,
    required TmdbRepository tmdb,
    required ShareRepository shares,
    required ListRepository lists,
    required SessionController session,
    this.seed,
  }) : _tmdb = tmdb,
       _shares = shares,
       _lists = lists,
       _session = session;

  final MediaType mediaType;
  final int itemId;

  /// Arama/keşiften gelirken biliniyorsa başlık ve görsel hemen gösterilir.
  final MediaSummary? seed;

  final TmdbRepository _tmdb;
  final ShareRepository _shares;
  final ListRepository _lists;
  final SessionController _session;

  static String tagFor(MediaType type, int id) => '${type.value}_$id';
  String get tag => tagFor(mediaType, itemId);

  final state = ViewState.loading.obs;

  final film = Rxn<Film>();
  final show = Rxn<Show>();
  final person = Rxn<Person>();

  final cast = <CastMember>[].obs; // film / dizi
  final credits = <MediaSummary>[].obs; // kişi
  final trailerKey = RxnString(); // https://youtu.be/<key>

  /// Bu içerik daha önce önerilmiş mi? (gizlenmiş paylaşımlar dahil)
  final isShared = false.obs;

  /// Önerinin kendisi (görünürse). isShared true ama burası null ise paylaşım gizlenmiştir.
  final share = Rxn<FeedItem>();

  /// Benim listelerim: favori / izledim / izleyeceğim.
  final memberships = <ListType>{}.obs;

  Worker? _loginWorker;

  // ---- arayüz için türden bağımsız alanlar ----

  String get title =>
      film.value?.title ??
      show.value?.name ??
      person.value?.name ??
      seed?.title ??
      '';

  /// Poster (film/dizi) ya da profil fotoğrafı (kişi). TmdbImage ile URL'ye çevir.
  String? get imagePath =>
      film.value?.posterPath ??
      show.value?.posterPath ??
      person.value?.profilePath ??
      seed?.imagePath;

  String? get backdropPath =>
      film.value?.backdropPath ?? show.value?.backdropPath;

  /// Özet (film/dizi) ya da biyografi (kişi).
  String? get overview =>
      film.value?.overview ?? show.value?.overview ?? person.value?.biography;

  /// "Öner" butonu görünsün mü?
  bool get canRecommend => !isShared.value;

  @override
  void onInit() {
    super.onInit();
    _loginWorker = ever<bool>(_session.loggedIn, (_) {
      _loadMembership();
      _loadShareInfo();
    });
    load();
  }

  @override
  void onClose() {
    _loginWorker?.dispose();
    super.onClose();
  }

  Future<void> load() async {
    state.value = ViewState.loading;
    try {
      switch (mediaType) {
        case MediaType.movie:
          film.value = await _tmdb.getFilm(itemId);
        case MediaType.tv:
          show.value = await _tmdb.getShow(itemId);
        case MediaType.person:
          person.value = await _tmdb.getPerson(itemId);
      }
    } catch (e) {
      errorMessage.value = AppException.from(e).message;
      state.value = ViewState.error;
      return;
    }

    // Ana içerik hazır, ekranı hemen göster; ikincil veriler arkadan gelsin.
    state.value = ViewState.success;
    await Future.wait([_loadExtras(), _loadShareInfo(), _loadMembership()]);
  }

  Future<void> _loadExtras() async {
    if (mediaType == MediaType.person) {
      await _safe(
        () async => credits.assignAll(await _tmdb.getPersonCredits(itemId)),
      );
      return;
    }
    // Kadro ve fragman bağımsız yüklenir; biri gelmezse sayfa yine çalışır.
    await Future.wait([
      _safe(() async => cast.assignAll(await _tmdb.getCast(mediaType, itemId))),
      _safe(
        () async =>
            trailerKey.value = await _tmdb.getTrailerKey(mediaType, itemId),
      ),
    ]);
  }

  Future<void> _safe(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {}
  }

  Future<void> _loadShareInfo() async {
    try {
      isShared.value = await _shares.isShared(mediaType, itemId);
      share.value = isShared.value
          ? await _shares.fetchShareForItem(mediaType, itemId)
          : null;
    } catch (_) {}
  }

  Future<void> _loadMembership() async {
    if (!_session.isLoggedInNow) {
      memberships.clear();
      return;
    }
    try {
      memberships.assignAll(await _lists.membership(mediaType, itemId));
    } catch (_) {}
  }

  /// Öner akışı dönüşünde ya da başka yerden güncelleme gerektiğinde çağrılır.
  Future<void> reloadShareInfo() => _loadShareInfo();

  /// "Öner" butonuna basılınca çağır. true dönerse öner akışı ekranına git:
  /// `Get.toNamed(route, arguments: {'type': ..., 'id': ..., 'title': ...})`.
  /// Giriş yoksa giriş istenir; arada başkası önerdiyse false döner.
  Future<bool> startRecommend() async {
    if (!await _session.ensureLoggedIn()) return false;
    final taken = await run(() => _shares.isShared(mediaType, itemId));
    if (taken == null) return false; // hata bildirildi
    if (taken) {
      isShared.value = true;
      await _loadShareInfo();
      handleError(const AlreadySharedException());
      return false;
    }
    return true;
  }

  /// Favori / izledim / izleyeceğim butonları (iyimser güncelleme).
  Future<void> toggleList(ListType list) async {
    if (!await _session.ensureLoggedIn()) return;
    final had = memberships.contains(list);
    if (had) {
      memberships.remove(list);
    } else {
      memberships.add(list);
    }
    try {
      if (had) {
        await _lists.remove(list, mediaType, itemId);
      } else {
        await _lists.add(list, mediaType, itemId);
      }
    } catch (e) {
      if (had) {
        memberships.add(list);
      } else {
        memberships.remove(list);
      }
      handleError(e);
    }
  }
}
