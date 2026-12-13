import 'package:shared_preferences/shared_preferences.dart';

/// Uygulama içi küçük kalıcı bayraklar (onboarding görüldü mü gibi).
/// Oturum verisi Supabase'in kendi deposunda tutulur; buraya dokunma.
class AppStorage {
  AppStorage._();

  static const _onboardingSeenKey = 'onboarding_seen_v1';

  static SharedPreferences? _prefs;

  /// bootstrap() içinde bir kez çağrılır.
  static Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  static bool get onboardingSeen =>
      _prefs?.getBool(_onboardingSeenKey) ?? false;

  static Future<void> markOnboardingSeen() async {
    await _prefs?.setBool(_onboardingSeenKey, true);
  }
}
