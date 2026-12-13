import 'dart:convert';

import 'package:get/get.dart';

import '../../core/config/legal.dart';
import '../../core/controllers/base_controller.dart';
import '../../core/controllers/session_controller.dart';
import '../../core/controllers/view_state.dart';
import '../../core/errors/app_exception.dart';
import '../../core/services/auth_service.dart';
import '../../data/models/profiles.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/repositories/profile_repository.dart';

/// Gizlilik ve KVKK ekranı: görünürlük ayarları, isteğe bağlı rızalar,
/// verilerimi indir, hesabımı sil, çıkış.
class PrivacySettingsController extends BaseController {
  PrivacySettingsController(
    this._profiles,
    this._account,
    this._auth,
    this._session,
  );

  final ProfileRepository _profiles;
  final AccountRepository _account;
  final AuthService _auth;
  final SessionController _session;

  final state = ViewState.loading.obs;
  final settings = const PrivacySettings().obs;

  /// rıza slug'ı -> güncel durum
  final consents = <String, ConsentStatus>{}.obs;

  bool get marketingGranted =>
      consents[ConsentSlug.marketingEmail]?.granted ?? false;
  bool get analyticsGranted =>
      consents[ConsentSlug.analytics]?.granted ?? false;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    state.value = ViewState.loading;
    try {
      settings.value = await _profiles.getPrivacySettings();
      consents.assignAll(await _profiles.getConsents());
      state.value = ViewState.success;
    } catch (e) {
      errorMessage.value = AppException.from(e).message;
      state.value = ViewState.error;
    }
  }

  // ---- görünürlük ayarları (iyimser güncelleme, hata olursa geri alır) ----

  Future<void> setShowFullName(bool value) =>
      _updateSettings(settings.value.copyWith(showFullName: value));

  Future<void> setShowAvatar(bool value) =>
      _updateSettings(settings.value.copyWith(showAvatar: value));

  Future<void> setShowLists(bool value) =>
      _updateSettings(settings.value.copyWith(showLists: value));

  Future<void> _updateSettings(PrivacySettings next) async {
    final before = settings.value;
    settings.value = next;
    final ok = await attempt(() => _profiles.updatePrivacySettings(next));
    if (!ok) settings.value = before;
  }

  // ---- isteğe bağlı açık rızalar ----

  Future<void> setMarketing(bool value) =>
      _setConsent(ConsentSlug.marketingEmail, value, Legal.marketingVersion);

  Future<void> setAnalytics(bool value) =>
      _setConsent(ConsentSlug.analytics, value, Legal.analyticsVersion);

  Future<void> _setConsent(String slug, bool value, String version) async {
    final before = consents[slug];
    consents[slug] = ConsentStatus(
      slug: slug,
      granted: value,
      documentVersion: version,
      updatedAt: DateTime.now(),
    );
    final ok = await attempt(() => _profiles.setConsent(slug, value, version));
    if (!ok) {
      if (before == null) {
        consents.remove(slug);
      } else {
        consents[slug] = before;
      }
    }
  }

  // ---- KVKK hakları ----

  /// Kullanıcının tüm verisini okunaklı JSON metni olarak döndürür
  /// (dosyaya yazma/paylaşma arayüzün işi). Hata olursa null.
  Future<String?> exportData() => run(() async {
        final data = await _account.exportMyData();
        return const JsonEncoder.withIndent('  ').convert(data);
      }, busy: true);

  /// Hesabı ve tüm verileri kalıcı siler. Arayüz önce açık bir onay almalı.
  Future<bool> deleteAccount() =>
      attempt(() => _auth.deleteAccount(), busy: true);

  Future<bool> signOut() => attempt(() => _auth.signOut(), busy: true);

  /// Ayarlar ekranı açıkken oturum bilgisi gerekirse.
  SessionController get session => _session;
}
