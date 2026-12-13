import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models/profiles.dart';
import '../../data/repositories/follow_repository.dart';
import '../../data/repositories/profile_repository.dart';
import '../config/legal.dart';
import '../services/auth_service.dart';
import 'base_controller.dart';

/// Uygulama boyunca yaşayan oturum controller'ı (InitialBinding'de kalıcı kaydedilir).
///
/// Giriş yapılınca kendi profilini, takip ettiklerini ve rıza durumunu yükler,
/// çıkış yapılınca hepsini temizler. Diğer controller'lar giriş gerektiren işlemlerden
/// önce [ensureLoggedIn]'i çağırır.
class SessionController extends BaseController {
  SessionController(this._auth, this._profiles, this._follows);

  final AuthService _auth;
  final ProfileRepository _profiles;
  final FollowRepository _follows;

  final loggedIn = false.obs;
  final profile = Rxn<MyProfile>();
  final followingIds = <String>{}.obs;

  /// true ise kullanıcı güncel aydınlatma metni / kullanım koşullarını henüz onaylamamıştır.
  /// Arayüz bu durumda bir onay ekranı göstermelidir.
  final consentRequired = false.obs;
  final isSessionLoading = false.obs;

  /// Arayüz bir giriş ekranı/diyaloğu açmak için bunu atayabilir
  /// (giriş başarılıysa true döndürmeli). Atanmazsa bir uyarı gösterilir.
  Future<bool> Function()? loginPrompt;

  Worker? _worker;
  String? _loadedFor;

  String? get userId => _auth.userId;
  bool get isLoggedInNow => _auth.isLoggedIn;
  bool isMe(String? id) => id != null && id == _auth.userId;
  bool isFollowing(String id) => followingIds.contains(id);

  @override
  void onInit() {
    super.onInit();
    _worker = ever<User?>(_auth.user, _onUserChanged);
    _onUserChanged(_auth.user.value);
  }

  @override
  void onClose() {
    _worker?.dispose();
    super.onClose();
  }

  void _onUserChanged(User? user) {
    final id = user?.id;
    loggedIn.value = id != null;
    if (id == _loadedFor)
      return; // token yenilemesi gibi aynı kullanıcı olayları
    _loadedFor = id;

    if (id == null) {
      profile.value = null;
      followingIds.clear();
      consentRequired.value = false;
      return;
    }
    loadSession();
  }

  Future<void> loadSession() async {
    isSessionLoading.value = true;
    try {
      await Future.wait([reloadProfile(), _loadFollowing(), refreshConsents()]);
    } finally {
      isSessionLoading.value = false;
    }
  }

  Future<void> reloadProfile() async {
    try {
      profile.value = await _profiles.getMyProfile();
    } catch (_) {
      // Profil yüklenemezse oturum yine de geçerli; arayüz null'ı yönetmeli.
    }
  }

  Future<void> _loadFollowing() async {
    try {
      followingIds
        ..clear()
        ..addAll(await _follows.myFollowingIds());
    } catch (_) {}
  }

  /// Zorunlu rızalar (aydınlatma + koşullar) güncel sürüm için verilmiş mi?
  Future<void> refreshConsents() async {
    try {
      final c = await _profiles.getConsents();
      bool ok(String slug, String version) =>
          c[slug]?.granted == true && c[slug]?.documentVersion == version;
      consentRequired.value =
          !ok(ConsentSlug.privacyNotice, Legal.privacyNoticeVersion) ||
          !ok(ConsentSlug.terms, Legal.termsVersion);
    } catch (_) {
      // Okunamadıysa kullanıcıyı gereksiz yere engelleme.
    }
  }

  /// Onay ekranındaki "Kabul ediyorum" butonu için.
  Future<bool> acceptRequiredConsents() => attempt(() async {
    await _profiles.setConsent(
      ConsentSlug.privacyNotice,
      true,
      Legal.privacyNoticeVersion,
    );
    await _profiles.setConsent(ConsentSlug.terms, true, Legal.termsVersion);
    consentRequired.value = false;
  }, busy: true);

  /// Giriş gerektiren işlemlerden önce çağır. false dönerse işleme devam etme.
  Future<bool> ensureLoggedIn() async {
    if (_auth.isLoggedIn) return true;
    final prompt = loginPrompt;
    if (prompt != null) {
      final ok = await prompt();
      return ok && _auth.isLoggedIn;
    }
    try {
      Get.snackbar(
        'Giriş gerekli',
        'Bu işlem için giriş yapmalısın.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (_) {}
    return false;
  }

  /// Takip et / takipten çık (iyimser güncelleme). Sonuçtaki takip durumunu döndürür.
  Future<bool> toggleFollow(String userId) async {
    if (!await ensureLoggedIn()) return isFollowing(userId);
    final was = isFollowing(userId);
    if (was) {
      followingIds.remove(userId);
    } else {
      followingIds.add(userId);
    }
    try {
      if (was) {
        await _follows.unfollow(userId);
      } else {
        await _follows.follow(userId);
      }
      return !was;
    } catch (e) {
      if (was) {
        followingIds.add(userId);
      } else {
        followingIds.remove(userId);
      }
      handleError(e);
      return was;
    }
  }
}
