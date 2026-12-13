import 'package:get/get.dart';

import '../../core/controllers/paginated_controller.dart';
import '../../core/controllers/session_controller.dart';
import '../../core/controllers/view_state.dart';
import '../../core/errors/app_exception.dart';
import '../../data/models/feed_item.dart';
import '../../data/models/profiles.dart';
import '../../data/repositories/follow_repository.dart';
import '../../data/repositories/profile_repository.dart';
import '../../data/repositories/share_repository.dart';

/// Bir kullanıcının herkese açık profili: bilgiler, istatistikler, takip durumu ve
/// o kullanıcının önerileri (`items`, sayfalı). Etiketle kaydet: tag = username.
class ProfileController extends PaginatedController<FeedItem> {
  ProfileController({
    required this.username,
    required ProfileRepository profiles,
    required ShareRepository shares,
    required SessionController session,
  })  : _profiles = profiles,
        _shares = shares,
        _session = session;

  final String username;
  final ProfileRepository _profiles;
  final ShareRepository _shares;
  final SessionController _session;

  static String tagFor(String username) => username;

  final profile = Rxn<PublicProfile>();
  final stats = ProfileStats.empty.obs;

  /// Üst bilgi alanının durumu (öneri listesinin durumu `state`'tedir).
  final headerState = ViewState.loading.obs;

  bool get isMe => _session.isMe(profile.value?.id);
  bool get isFollowing =>
      profile.value != null && _session.isFollowing(profile.value!.id);

  @override
  int get pageSize => 20;

  @override
  Object? idOf(FeedItem item) => item.shareId;

  @override
  void onInit() {
    super.onInit();
    loadProfile();
  }

  Future<void> loadProfile() async {
    headerState.value = ViewState.loading;
    try {
      final p = await _profiles.getPublicByUsername(username);
      if (p == null) {
        errorMessage.value = 'Kullanıcı bulunamadı.';
        headerState.value = ViewState.error;
        state.value = ViewState.error;
        return;
      }
      profile.value = p;
      headerState.value = ViewState.success;
      await Future.wait([_loadStats(p.id), refreshList()]);
    } catch (e) {
      errorMessage.value = AppException.from(e).message;
      headerState.value = ViewState.error;
      state.value = ViewState.error;
    }
  }

  Future<void> _loadStats(String userId) async {
    try {
      stats.value = await _profiles.getStats(userId);
    } catch (_) {}
  }

  @override
  Future<List<FeedItem>> fetchPage(int page, int size) async {
    final p = profile.value;
    if (p == null) return const [];
    return _shares.fetchFeed(page: page, size: size, userId: p.id);
  }

  /// Takip et / bırak. Takipçi sayısını yerelde günceller.
  Future<void> toggleFollow() async {
    final p = profile.value;
    if (p == null || isMe) return;
    final was = _session.isFollowing(p.id);
    final now = await _session.toggleFollow(p.id);
    if (now == was) return; // işlem olmadı (giriş yok / hata)
    final s = stats.value;
    stats.value = ProfileStats(
      shares: s.shares,
      followers: s.followers + (now ? 1 : -1),
      following: s.following,
    );
  }

  Future<void> refreshAll() => loadProfile();
}

enum FollowListMode { followers, following }

/// Takipçiler / takip edilenler listesi.
class FollowListController extends PaginatedController<PublicProfile> {
  FollowListController({
    required this.userId,
    required this.mode,
    required FollowRepository follows,
  }) : _follows = follows;

  final String userId;
  final FollowListMode mode;
  final FollowRepository _follows;

  static String tagFor(String userId, FollowListMode mode) =>
      '${mode.name}_$userId';

  @override
  int get pageSize => 30;

  @override
  Object? idOf(PublicProfile item) => item.id;

  @override
  void onInit() {
    super.onInit();
    refreshList();
  }

  @override
  Future<List<PublicProfile>> fetchPage(int page, int size) =>
      mode == FollowListMode.followers
          ? _follows.followersOf(userId, page: page, size: size)
          : _follows.followingOf(userId, page: page, size: size);
}
