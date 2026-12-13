import 'package:get/get.dart';

import '../../core/controllers/paginated_controller.dart';
import '../../core/controllers/session_controller.dart';
import '../../core/controllers/view_state.dart';
import '../../data/models/profiles.dart';
import '../../data/repositories/profile_repository.dart';

/// Kullanıcı adına göre uygulama içi arama (public_profiles view'ı).
/// Arama ekranının "Kullanıcılar" modunda kullanılır.
class UserSearchController extends PaginatedController<PublicProfile> {
  UserSearchController(this._profiles, this._session);

  final ProfileRepository _profiles;
  final SessionController _session;

  /// Arama kutusu: `controller.query.value = text` (400 ms bekleyip arar).
  final query = ''.obs;

  Worker? _debounce;

  @override
  bool computeHasMore(List<PublicProfile> page) => page.isNotEmpty;

  @override
  Object? idOf(PublicProfile item) => item.id;

  bool isMe(PublicProfile p) => _session.isMe(p.id);
  bool isFollowing(PublicProfile p) => _session.isFollowing(p.id);

  /// Takip et/bırak; listeyi yenilemeden sayaç/yazı güncel tutulur.
  Future<bool> toggleFollow(PublicProfile p) => _session.toggleFollow(p.id);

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
  Future<List<PublicProfile>> fetchPage(int page, int size) =>
      _profiles.searchUsers(query.value, limit: size, page: page);

  void clear() => query.value = '';
}
