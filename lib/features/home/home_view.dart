import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../core/controllers/session_controller.dart';
import '../auth/auth_controller.dart';

/// Geçici ana ekran: auth akışını uçtan uca test etmek için.
/// Feed / keşif / liste ekranları bu yapıya bağlanacak.
class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final session = Get.find<SessionController>();
    final auth = Get.find<AuthController>();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Movitivi'),
        actions: [
          IconButton(
            tooltip: 'Çıkış yap',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              final ok = await auth.signOut();
              if (ok) Get.offAllNamed(Routes.login);
            },
          ),
        ],
      ),
      body: Obx(
        () => session.isSessionLoading.value
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  // Zorunlu rıza hatırlatması (eski sürüm onaylamış kullanıcılara)
                  if (session.consentRequired.value) ...[
                    Card(
                      color: AppColors.surfaceHigh,
                      shape: RoundedRectangleBorder(
                          borderRadius: AppRadius.card),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Güncel aydınlatma metni ve kullanım koşulları',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'Devam etmek için güncel metinleri onaylaman '
                              'gerekiyor.',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: AppColors.textMid),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            FilledButton(
                              onPressed: session.acceptRequiredConsents,
                              child: const Text('Kabul ediyorum'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  Center(
                    child: Column(
                      children: [
                        const Icon(Icons.local_movies_rounded,
                            size: 64, color: AppColors.primary),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          session.profile.value != null
                              ? 'Hoş geldin, @${session.profile.value!.username}!'
                              : 'Hoş geldin!',
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Akış, keşif ve liste ekranları buraya gelecek.',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: AppColors.textMid),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
