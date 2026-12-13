import 'package:get/get.dart';

import '../../core/controllers/paginated_controller.dart';
import '../../core/controllers/session_controller.dart';
import '../../data/models/feed_item.dart';
import '../../data/models/media_type.dart';
import '../../data/repositories/follow_repository.dart';
import '../../data/repositories/share_repository.dart';

enum FeedTab { all, following }

/// Ana sayfa akışı: herkes / takip ettiklerim, tür filtresi, "katılıyorum".
class FeedController extends PaginatedController<FeedItem> {
  FeedController(this._shares, this._follows, this._session);

  final ShareRepository _shares;
  final FollowRepository _follows;
  final SessionController _session;

  final tab = FeedTab.all.obs;
  final mediaFilter = Rxn<MediaType>();

  List<String> _followingIds = const [];
  Worker? _loginWorker;

  @override
  Object? idOf(FeedItem item) => item.shareId;

  @override
  void onInit() {
    super.onInit();
    // Giriş/çıkışta "katılıyorum" durumları ve takip sekmesi değişir.
    _loginWorker = ever<bool>(_session.loggedIn, (loggedIn) {
      if (!loggedIn && tab.value == FeedTab.following) tab.value = FeedTab.all;
      refreshList(silent: true);
    });
    refreshList();
  }

  @override
  void onClose() {
    _loginWorker?.dispose();
    super.onClose();
  }

  @override
  Future<List<FeedItem>> fetchPage(int page, int size) async {
    final following = tab.value == FeedTab.following;
    if (following && page == 0) {
      _followingIds = await _follows.myFollowingIds();
    }
    return _shares.fetchFeed(
      page: page,
      size: size,
      mediaType: mediaFilter.value,
      userIds: following ? _followingIds : null,
    );
  }

  Future<void> setTab(FeedTab value) async {
    if (value == tab.value) return;
    if (value == FeedTab.following && !await _session.ensureLoggedIn()) return;
    tab.value = value;
    await refreshList();
  }

  Future<void> setMediaFilter(MediaType? type) async {
    if (type == mediaFilter.value) return;
    mediaFilter.value = type;
    await refreshList();
  }

  /// "Katılıyorum" butonu (iyimser güncelleme, hata olursa geri alır).
  Future<void> toggleAgreement(FeedItem item) async {
    if (!await _session.ensureLoggedIn()) return;
    final i = items.indexWhere((e) => e.shareId == item.shareId);
    if (i < 0) return;

    final before = items[i];
    final agreeing = !before.agreedByMe;
    items[i] = before.copyWith(
      agreedByMe: agreeing,
      agreementCount: before.agreementCount + (agreeing ? 1 : -1),
    );

    try {
      if (agreeing) {
        await _shares.agree(item.shareId);
      } else {
        await _shares.unagree(item.shareId);
      }
    } catch (e) {
      final j = items.indexWhere((x) => x.shareId == item.shareId);
      if (j >= 0) items[j] = before;
      handleError(e);
    }
  }

  /// Yorumlar ekranı bir yorum eklediğinde/sildiğinde sayaçları senkron tutar.
  void adjustCommentCount(int shareId, int delta) {
    final i = items.indexWhere((e) => e.shareId == shareId);
    if (i < 0) return;
    final cur = items[i];
    final next = cur.commentCount + delta;
    items[i] = cur.copyWith(commentCount: next < 0 ? 0 : next);
  }

  Future<bool> report(FeedItem item, {String? reason}) async {
    if (!await _session.ensureLoggedIn()) return false;
    return attempt(() => _shares.report(item.shareId, reason: reason));
  }

  /// Sadece kendi paylaşımın. Silinen içerik tekrar önerilebilir hale gelir.
  Future<bool> deleteOwn(FeedItem item) async {
    if (!_session.isMe(item.userId)) return false;
    final ok = await attempt(() => _shares.deleteShare(item.shareId));
    if (ok) items.removeWhere((e) => e.shareId == item.shareId);
    return ok;
  }

  /// Takip sekmesinde "kimseyi takip etmiyorsun" mesajını ayırt etmek için.
  bool get followsNobody => _session.followingIds.isEmpty;
}
