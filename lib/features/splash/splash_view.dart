import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import 'splash_controller.dart';

/// Açılış ekranı: logo animasyonu + yükleme göstergesi.
/// Yönlendirme kararı [SplashController] içinde verilir.
class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<SplashController>();
    final size = MediaQuery.sizeOf(context);

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.6),
            radius: 1.4,
            colors: [AppColors.surface, AppColors.background],
          ),
        ),
        child: Center(
          child: Obx(
            () => AnimatedOpacity(
              opacity: c.logoOpacity.value,
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOut,
              child: AnimatedScale(
                scale: c.logoScale.value,
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutBack,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Geçici logo: kendi logon geldiğinde Image.asset ile değiştir.
                    Icon(
                      Icons.local_movies_rounded,
                      size: size.height * 0.12,
                      color: AppColors.primary,
                    ),
                    SizedBox(height: size.height * 0.02),
                    Text(
                      'Movitivi',
                      style: Theme.of(context)
                          .textTheme
                          .displaySmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      'İzlediklerini paylaş, önerileri keşfet',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: AppColors.textMid),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: const Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
      ),
    );
  }
}
