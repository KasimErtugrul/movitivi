import '../../core/config/legal.dart';
import '../../core/controllers/base_controller.dart';
import '../../core/controllers/session_controller.dart';
import '../../core/errors/app_exception.dart';
import '../../core/services/auth_service.dart';
import '../../data/models/profiles.dart';
import '../../data/repositories/profile_repository.dart';
import 'username_checker.dart';

enum SignUpOutcome {
  /// Hesap açıldı ve oturum başladı.
  signedIn,

  /// Hesap açıldı, e-postadaki doğrulama bağlantısı bekleniyor.
  needsEmailConfirmation,

  /// Hata oldu (mesaj `errorMessage`'da / snackbar'da).
  failed,
}

/// Giriş, kayıt, şifre sıfırlama, çıkış ve hesap silme.
class AuthController extends BaseController {
  AuthController(this._auth, this._profiles, this._session)
    : usernameChecker = UsernameChecker(_profiles);

  final AuthService _auth;
  final ProfileRepository _profiles;
  final SessionController _session;

  /// Kayıt formundaki kullanıcı adı alanı için.
  final UsernameChecker usernameChecker;

  @override
  void onClose() {
    usernameChecker.dispose();
    super.onClose();
  }

  Future<bool> signIn(String email, String password) {
    if (email.trim().isEmpty || password.isEmpty) {
      handleError(
        const ValidationException(message: 'E-posta ve şifreyi gir.'),
      );
      return Future.value(false);
    }
    return attempt(
      () => _auth.signIn(email: email, password: password),
      busy: true,
    );
  }

  Future<bool> signInWithGoogle({String? redirectTo}) =>
      attempt(() => _auth.signInWithGoogle(redirectTo: redirectTo), busy: true);

  /// [acceptedTerms]: aydınlatma metni ve kullanım koşulları onay kutusu.
  /// [marketingOptIn]: pazarlama e-postası için ayrı ve isteğe bağlı rıza.
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    required String username,
    String name = '',
    String surname = '',
    required bool acceptedTerms,
    bool marketingOptIn = false,
  }) async {
    if (!acceptedTerms) {
      handleError(
        const ValidationException(
          message: 'Devam etmek için aydınlatma metnini ve kullanım koşullarını onaylamalısın.',
        ),
      );
      return SignUpOutcome.failed;
    }
    if (!UsernameChecker.isValid(username)) {
      handleError(
        const ValidationException(
          message: 'Kullanıcı adı 3-20 karakter olmalı; harf, rakam ve alt çizgi içerebilir.',
        ),
      );
      return SignUpOutcome.failed;
    }
    if (usernameChecker.status.value == UsernameStatus.taken) {
      handleError(
        const ValidationException(
          message: 'Bu kullanıcı adı başkası tarafından kullanılıyor.',
        ),
      );
      return SignUpOutcome.failed;
    }

    isBusy.value = true;
    try {
      clearError();
      final needsConfirmation = await _auth.signUp(
        email: email,
        password: password,
        username: username,
        name: name,
        surname: surname,
      );
      if (needsConfirmation) {
        // Oturum yok, rıza kayıtları ilk girişte SessionController.consentRequired
        // üzerinden alınır.
        return SignUpOutcome.needsEmailConfirmation;
      }
      await _recordConsents(marketingOptIn);
      return SignUpOutcome.signedIn;
    } catch (e) {
      handleError(e);
      return SignUpOutcome.failed;
    } finally {
      isBusy.value = false;
    }
  }

  Future<void> _recordConsents(bool marketingOptIn) async {
    try {
      await _profiles.setConsent(
        ConsentSlug.privacyNotice,
        true,
        Legal.privacyNoticeVersion,
      );
      await _profiles.setConsent(ConsentSlug.terms, true, Legal.termsVersion);
      if (marketingOptIn) {
        await _profiles.setConsent(
          ConsentSlug.marketingEmail,
          true,
          Legal.marketingVersion,
        );
      }
    } catch (_) {
      // Yazılamadıysa SessionController onay ekranı ile tekrar isteyecek.
    } finally {
      await _session.refreshConsents();
    }
  }

  Future<bool> sendPasswordReset(String email, {String? redirectTo}) {
    if (email.trim().isEmpty) {
      handleError(const ValidationException(message: 'E-posta adresini gir.'));
      return Future.value(false);
    }
    return attempt(
      () => _auth.sendPasswordReset(email, redirectTo: redirectTo),
      busy: true,
    );
  }

  Future<bool> updatePassword(String newPassword) {
    if (newPassword.length < 6) {
      handleError(
        const ValidationException(message: 'Şifre en az 6 karakter olmalı.'),
      );
      return Future.value(false);
    }
    return attempt(() => _auth.updatePassword(newPassword), busy: true);
  }

  Future<bool> signOut() => attempt(() => _auth.signOut(), busy: true);
}
