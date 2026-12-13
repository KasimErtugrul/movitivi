import 'package:get/get.dart';

import '../features/auth/auth_binding.dart';
import '../features/auth/views/forgot_password_view.dart';
import '../features/auth/views/login_view.dart';
import '../features/auth/views/register_view.dart';
import '../features/home/home_binding.dart';
import '../features/home/home_view.dart';
import '../features/onboarding/onboarding_binding.dart';
import '../features/onboarding/onboarding_view.dart';
import '../features/splash/splash_binding.dart';
import '../features/splash/splash_view.dart';

/// Tüm sayfa yolları. Navigasyon: `Get.toNamed(Routes.login)` vb.
abstract final class Routes {
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const login = '/auth/login';
  static const register = '/auth/register';
  static const forgotPassword = '/auth/forgot-password';
  static const home = '/home';
}

class AppPages {
  static final pages = <GetPage>[
    GetPage(name: Routes.splash, page: () => const SplashView(),
        binding: SplashBinding()),
    GetPage(name: Routes.onboarding, page: () => const OnboardingView(),
        binding: OnboardingBinding()),
    GetPage(name: Routes.login, page: () => const LoginView(),
        binding: AuthBinding()),
    GetPage(name: Routes.register, page: () => const RegisterView(),
        binding: AuthBinding()),
    GetPage(name: Routes.forgotPassword, page: () => const ForgotPasswordView(),
        binding: AuthBinding()),
    GetPage(name: Routes.home, page: () => const HomeView(),
        binding: HomeBinding()),
  ];
}
