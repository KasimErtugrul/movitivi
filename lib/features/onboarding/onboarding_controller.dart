import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes.dart';
import '../../core/utils/app_storage.dart';

/// Onboarding sayfalarının içeriği. Görselleri ikonla temsil eder;
/// tasarım dosyası geldiğinde [illustration] alanı image asset'e çevrilir.
class OnboardingPage {
  const OnboardingPage({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;
}

class OnboardingController extends GetxController {
  final pageController = PageController();
  final pageIndex = 0.obs;

  final pages = const <OnboardingPage>[
    OnboardingPage(
      icon: Icons.local_movies_rounded,
      title: 'İzlediklerini paylaş',
      description:
          'Film ve dizilere oy ver, yorumunu yaz; listelerini arkadaşlarınla '
          'oluştur. Tüm izleme geçmişin tek yerde toplansın.',
    ),
    OnboardingPage(
      icon: Icons.explore_rounded,
      title: 'Yeni şeyler keşfet',
      description:
          'Arkadaşlarının önerilerini akışında gör, TMDB’nin dev kataloğunda '
          'tür ve kişiye göre ara. Eski klasiklerden yeni çıkanlara hepsi elinin altında.',
    ),
    OnboardingPage(
      icon: Icons.group_rounded,
      title: 'Topluluğa katıl',
      description:
          'Takip ettiğin kişilerin izlediklerini gör, paylaşım yorumlarla '
          'tartış. Beğendiğin önerileri kendi listene ekle.',
    ),
  ];

  bool get isLast => pageIndex.value == pages.length - 1;

  void onPageChanged(int index) => pageIndex.value = index;

  void nextPage() {
    if (isLast) {
      finish();
      return;
    }
    pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  void skip() => finish();

  /// "Başla" / "Atla": bayrağı kalıcı işaretle ve giriş ekranına geç.
  Future<void> finish() async {
    await AppStorage.markOnboardingSeen();
    Get.offAllNamed(Routes.login);
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }
}
