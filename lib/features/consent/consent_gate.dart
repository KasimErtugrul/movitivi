import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../core/config/legal.dart';
import '../../core/controllers/base_controller.dart';
import '../../core/controllers/session_controller.dart';

/// Zorunlu rıza kapısı: güncel aydınlatma metni ve kullanım koşulları
/// onaylanmadıysa ana ekranın üzerine tam ekran yerleşir ve kapatılamaz.
///
/// [SessionController.consentRequired] her oturum yüklemesinde
/// `current_consents` view'ından hesaplanır; metin sürümü yükseldiğinde
/// kullanıcı buraya tekrar düşer (KVKK uyumluluk).
class ConsentGateController extends BaseController {
  ConsentGateController(this._session);

  final SessionController _session;

  /// "Kabul ediyorum" butonu. Başarılıysa kapı kendini kaldırır.
  Future<bool> accept() => _session.acceptRequiredConsents();
}

class ConsentGateView extends StatelessWidget {
  const ConsentGateView({super.key, required this.session});

  final SessionController session;

  @override
  Widget build(BuildContext context) {
    final c = Get.isRegistered<ConsentGateController>()
        ? Get.find<ConsentGateController>()
        : Get.put(ConsentGateController(session), permanent: true);

    return Positioned.fill(
      child: ColoredBox(
        color: AppColors.background.withValues(alpha: 0.98),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: AppSpacing.xl),
                    const Icon(
                      Icons.verified_user_outlined,
                      size: 56,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Güncel kullanım koşulları',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Movitivi\'yi kullanmaya devam etmek için güncel '
                      'aydınlatma metnini ve kullanım koşullarını onaylaman '
                      'gerekiyor.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AppColors.textMid, height: 1.5),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    _ConsentCard(
                      title: 'Aydınlatma Metni',
                      description:
                          'Hangi verilerin nasıl işlendiğini ve haklarını '
                          'özetleyen metin (sürüm ${Legal.privacyNoticeVersion}).',
                      onOpen: () => _open(context, true),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _ConsentCard(
                      title: 'Kullanım Koşulları',
                      description:
                          'Platformun kuralları ve hesabının kullanımına '
                          'ilişkin şartlar (sürüm ${Legal.termsVersion}).',
                      onOpen: () => _open(context, false),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Obx(
                      () => c.isBusy.value
                          ? const Center(child: CircularProgressIndicator())
                          : FilledButton.icon(
                              onPressed: c.accept,
                              icon: const Icon(Icons.check_rounded),
                              label: const Text('Kabul ediyorum'),
                            ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _open(BuildContext context, bool isPrivacy) {
    Get.defaultDialog(
      title: isPrivacy ? 'Aydınlatma Metni' : 'Kullanım Koşulları',
      titleStyle: const TextStyle(fontWeight: FontWeight.w700),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 420),
        child: SingleChildScrollView(
          child: Text(
            isPrivacy ? Legal.privacyNoticeSummary : Legal.termsSummary,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(height: 1.5, color: AppColors.textMid),
          ),
        ),
      ),
      textConfirm: 'Tamam',
      onConfirm: Get.back,
    );
  }
}

class _ConsentCard extends StatelessWidget {
  const _ConsentCard({
    required this.title,
    required this.description,
    required this.onOpen,
  });

  final String title;
  final String description;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.textMid, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          TextButton(onPressed: onOpen, child: const Text('Oku')),
        ],
      ),
    );
  }
}
