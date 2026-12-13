import 'package:get/get.dart';

import '../../core/controllers/base_controller.dart';
import '../../core/controllers/session_controller.dart';
import '../../core/errors/app_exception.dart';
import '../../data/models/profiles.dart';
import '../../data/repositories/profile_repository.dart';
import '../auth/username_checker.dart';

/// Profil düzenleme: kullanıcı adı, ad, soyad, avatar adresi.
class EditProfileController extends BaseController {
  EditProfileController(this._profiles, this._session) {
    usernameChecker = UsernameChecker(
      _profiles,
      ownUsername: () => _session.profile.value?.username,
    );
  }

  final ProfileRepository _profiles;
  final SessionController _session;

  late final UsernameChecker usernameChecker;

  /// Form alanlarını doldurmak için mevcut profil (null olabilir: yüklenmemiş).
  Rxn<MyProfile> get current => _session.profile;

  @override
  void onInit() {
    super.onInit();
    if (_session.profile.value == null) _session.reloadProfile();
  }

  @override
  void onClose() {
    usernameChecker.dispose();
    super.onClose();
  }

  /// Sadece değişen alanları gönderir. Başarılıysa true.
  Future<bool> save({
    required String username,
    required String name,
    required String surname,
    String? avatarUrl,
  }) async {
    final me = _session.profile.value;
    if (me == null) {
      handleError(const UnauthorizedException());
      return false;
    }
    if (!UsernameChecker.isValid(username)) {
      handleError(
        const ValidationException(
          message: 'Kullanıcı adı 3-20 karakter olmalı; harf, rakam ve alt çizgi içerebilir.',
        ),
      );
      return false;
    }
    if (username.trim() != me.username &&
        usernameChecker.status.value == UsernameStatus.taken) {
      handleError(
        const ValidationException(
          message: 'Bu kullanıcı adı başkası tarafından kullanılıyor.',
        ),
      );
      return false;
    }

    final ok = await attempt(() async {
      await _profiles.updateMyProfile(
        username: username.trim() != me.username ? username.trim() : null,
        name: name.trim() != me.name ? name : null,
        surname: surname.trim() != me.surname ? surname : null,
        avatarUrl: (avatarUrl != null && avatarUrl != me.avatarUrl)
            ? avatarUrl
            : null,
      );
      await _session.reloadProfile();
    }, busy: true);
    return ok;
  }
}
