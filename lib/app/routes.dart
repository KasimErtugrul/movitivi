import 'package:get/get.dart';

import '../features/auth/auth_binding.dart';
import '../features/auth/views/forgot_password_view.dart';
import '../features/auth/views/login_view.dart';
import '../features/auth/views/register_view.dart';
import '../features/comments/comments_binding.dart';
import '../features/comments/comments_view.dart';
import '../features/home/home_binding.dart';
import '../features/home/home_view.dart';
import '../features/lists/lists_binding.dart';
import '../features/lists/lists_view.dart';
import '../features/media_detail/media_detail_binding.dart';
import '../features/media_detail/media_detail_view.dart';
import '../features/onboarding/onboarding_binding.dart';
import '../features/onboarding/onboarding_view.dart';
import '../features/profile/profile_binding.dart';
import '../features/profile/views/profile_page.dart';
import '../features/profile/follow_list_view.dart';
import '../features/search/search_binding.dart';
import '../features/search/search_view.dart';
import '../features/settings/settings_binding.dart';
import '../features/settings/views/edit_profile_view.dart';
import '../features/settings/views/privacy_settings_view.dart';
import '../features/share_flow/share_flow_binding.dart';
import '../features/share_flow/share_flow_view.dart';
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

  /// Argümanlar: {'shareId': int}
  static const comments = '/comments';

  /// Argümanlar: {'type': MediaType, 'id': int, 'title': String}
  static const shareFlow = '/share-flow';

  /// Film / dizi / kişi detayı.
  /// Argümanlar: {'type': MediaType, 'id': int, 'summary': MediaSummary? (isteğe bağlı)}
  static const mediaDetail = '/media-detail';

  /// Film / dizi / kişi arama ekranı (argüman yok).
  static const search = '/search';

  /// Kullanıcı profili (kendi ya da başkasının).
  /// Argümanlar: {'username': String}
  static const profile = '/profile';

  /// Takipçi / takip edilenler listesi.
  /// Argümanlar: {'userId': String, 'mode': FollowListMode}
  static const followList = '/profile/follow-list';

  /// Kullanıcı listeleri. Argümanlar: {'userId': String?} — yoksa kendi listen.
  /// Kendi listelerin ana sekmede; bu rota başkasının (herkese açık) listesi için.
  static const userLists = '/lists';

  /// Gizlilik ve hesap ayarları (argüman yok).
  static const privacySettings = '/settings/privacy';

  /// Profil düzenleme (argüman yok).
  static const editProfile = '/settings/edit-profile';
}

class AppPages {
  static final pages = <GetPage>[
    GetPage(
      name: Routes.splash,
      page: () => const SplashView(),
      binding: SplashBinding(),
    ),
    GetPage(
      name: Routes.onboarding,
      page: () => const OnboardingView(),
      binding: OnboardingBinding(),
    ),
    GetPage(
      name: Routes.login,
      page: () => const LoginView(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: Routes.register,
      page: () => const RegisterView(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: Routes.forgotPassword,
      page: () => const ForgotPasswordView(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: Routes.home,
      page: () => const HomeView(),
      binding: HomeBinding(),
    ),
    GetPage(
      name: Routes.comments,
      page: () => const CommentsView(),
      binding: CommentsBinding(),
    ),
    GetPage(
      name: Routes.shareFlow,
      page: () => const ShareFlowView(),
      binding: ShareFlowBinding(),
    ),
    GetPage(
      name: Routes.mediaDetail,
      page: () => const MediaDetailView(),
      binding: MediaDetailBinding(),
    ),
    GetPage(
      name: Routes.search,
      page: () => const SearchView(),
      binding: SearchBinding(),
    ),
    GetPage(
      name: Routes.profile,
      page: () => const ProfilePage(),
      binding: ProfileBinding(),
    ),
    GetPage(
      name: Routes.followList,
      page: () => const FollowListView(),
      binding: FollowListBinding(),
    ),
    GetPage(
      name: Routes.userLists,
      page: () => const ListsView.asRoute(),
      binding: ListsBinding(),
    ),
    GetPage(
      name: Routes.privacySettings,
      page: () => const PrivacySettingsView(),
      binding: PrivacySettingsBinding(),
    ),
    GetPage(
      name: Routes.editProfile,
      page: () => const EditProfileView(),
      binding: EditProfileBinding(),
    ),
  ];
}
