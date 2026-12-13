import 'dart:async';

import 'package:get/get.dart';

import '../../app/routes.dart';
import '../../core/services/auth_service.dart';
import '../../core/utils/app_storage.dart';

/// Açılışta yönlenmeyi kararlaştırır:
/// - İlk açılışsa onboarding
/// - Oturum açıksa home
/// - Değilse login
///
/// Ayrıca logo animasyonuna en az [minSplashDuration] süre tanır ki
/// açılış ekranı bir anlığına bile "yanıp sönmesin".
class SplashController extends GetxController {
  SplashController(this._auth);

  final AuthService _auth;

  static const minSplashDuration = Duration(milliseconds: 1600);

  final logoScale = 0.9.obs;
  final logoOpacity = 0.0.obs;
  Timer? _timer;

  @override
  void onInit() {
    super.onInit();
    _startIntro();
    _timer = Timer(minSplashDuration, _navigate);
  }

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
  }

  void _startIntro() {
    Future.delayed(const Duration(milliseconds: 100), () {
      logoOpacity.value = 1.0;
      logoScale.value = 1.0;
    });
  }

  void _navigate() {
    if (_auth.isLoggedIn) {
      Get.offAllNamed(Routes.home);
      return;
    }
    if (AppStorage.onboardingSeen) {
      Get.offAllNamed(Routes.login);
      return;
    }
    Get.offAllNamed(Routes.onboarding);
  }
}
