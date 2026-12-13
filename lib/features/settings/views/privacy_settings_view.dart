import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../app/routes.dart' as routes;
import '../../../app/theme.dart';
import '../../../core/config/legal.dart';
import '../../../core/controllers/view_state.dart';
import '../privacy_settings_controller.dart';

/// Gizlilik ve hesap ayarları: görünürlük anahtarları, isteğe bağlı rızalar,
/// verilerimi indir (KVKK), hesabımı sil ve çıkış.
class PrivacySettingsView extends StatelessWidget {
  const PrivacySettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<PrivacySettingsController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Gizlilik ve Hesap')),
      body: Obx(() {
        switch (c.state.value) {
          case ViewState.loading:
            return const Center(child: CircularProgressIndicator());
          case ViewState.error:
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 48,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    c.errorMessage.value ?? 'Bir sorun oluştu.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  OutlinedButton.icon(
                    onPressed: c.load,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Tekrar dene'),
                  ),
                ],
              ),
            );
          case ViewState.empty:
          case ViewState.success:
            return _SettingsBody(controller: c);
        }
      }),
    );
  }
}

class _SettingsBody extends StatelessWidget {
  const _SettingsBody({required this.controller});

  final PrivacySettingsController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final s = controller.settings.value;
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          _Section(
            title: 'Profil görünümü',
            subtitle:
                'Bu ayarlar diğer kullanıcıların senin hakkında '
                'ne göreceğini belirler.',
            children: [
              // Not: Bu ekranın reaktif kapsamı yukarıdaki Obx'tir; orada
              // settings.value okunduğu için her değişimde gövde yeniden
              // kurulur. _SwitchTile'ları ayrıca Obx'e sarmak gereksizdir ve
              // kapsam içinde observable okunmadığı için "improper use of
              // GetX" hatası verir.
              _SwitchTile(
                icon: Icons.badge_outlined,
                title: 'Adımı ve soyadımı göster',
                subtitle:
                    'Kapalıysa diğerleri yalnızca kullanıcı '
                    'adını görür.',
                value: s.showFullName,
                onChanged: controller.setShowFullName,
              ),
              _SwitchTile(
                icon: Icons.face_outlined,
                title: 'Avatarımı göster',
                subtitle: 'Kapalıysa profilinde harf simgesi görünür.',
                value: s.showAvatar,
                onChanged: controller.setShowAvatar,
              ),
              _SwitchTile(
                icon: Icons.bookmark_outline,
                title: 'Listelerimi göster',
                subtitle:
                    'Favori, izledim ve izleyeceğim listelerin diğer '
                    'kullanıcılara açık olur.',
                value: s.showLists,
                onChanged: controller.setShowLists,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _Section(
            title: 'İsteğe bağlı rızalar',
            subtitle:
                'Bunları istediğin zaman açıp kapatabilirsin; '
                'kapattığında eskisi kadar veri işlenmez.',
            children: [
              // Not: rıza durumu consents RxMap'i üzerinden reaktif olarak
              // okunuyor; ayrıca Obx sarmasına gerek yok.
              _SwitchTile(
                icon: Icons.mark_email_unread_outlined,
                title: 'Pazarlama e-postaları',
                subtitle:
                    'Yenilikler ve etkinlik haberleri '
                    '(sürüm ${Legal.marketingVersion}).',
                value: controller.marketingGranted,
                onChanged: controller.setMarketing,
              ),
              _SwitchTile(
                icon: Icons.insights_outlined,
                title: 'Kullanım analitiği',
                subtitle:
                    'Uygulamanın daha iyi çalışması için anonim '
                    'kullanım verisi (sürüm ${Legal.analyticsVersion}).',
                value: controller.analyticsGranted,
                onChanged: controller.setAnalytics,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _Section(
            title: 'Verilerim (KVKK)',
            subtitle:
                'Hakkındaki tüm kayıtları indirebilir, hesabını '
                'kalıcı olarak silebilirsin.',
            children: [
              _ActionTile(
                icon: Icons.download_outlined,
                title: 'Verilerimi indir',
                subtitle: 'JSON dosyası olarak görüntüle ve kopyala.',
                onTap: () => _exportData(context),
              ),
              _ActionTile(
                icon: Icons.delete_forever_outlined,
                title: 'Hesabımı sil',
                subtitle: 'Bu işlem geri alınamaz; tüm verilerin kaldırılır.',
                danger: true,
                onTap: () => _confirmDeleteAccount(context),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              foregroundColor: Theme.of(context).colorScheme.error,
              side: BorderSide(color: Theme.of(context).colorScheme.error),
            ),
            onPressed: () => _confirmSignOut(context),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Çıkış yap'),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      );
    });
  }

  // ---- KVKK: veri dışa aktarma ----

  Future<void> _exportData(BuildContext context) async {
    final json = await controller.exportData();
    if (json == null) return; // hata zaten bildirildi

    Get.defaultDialog(
      title: 'Verilerim',
      titleStyle: const TextStyle(fontWeight: FontWeight.w700),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceHigh,
                  borderRadius: AppRadius.field,
                  border: Border.all(color: AppColors.outline),
                ),
                padding: const EdgeInsets.all(AppSpacing.md),
                child: SingleChildScrollView(
                  child: SelectableText(
                    json,
                    style: const TextStyle(
                      fontSize: 12,
                      fontFamily: 'monospace',
                      color: AppColors.textMid,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: json));
                    Get.snackbar(
                      'Kopyalandı',
                      'Verilerin panoya kopyalandı.',
                      snackPosition: SnackPosition.BOTTOM,
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Kopyala'),
                ),
                const SizedBox(width: AppSpacing.sm),
                FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                  onPressed: Get.back,
                  child: const Text('Kapat'),
                ),
              ],
            ),
          ],
        ),
      ),
      barrierDismissible: true,
    );
  }

  // ---- Hesap silme ----

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final confirmController = TextEditingController();
    final canConfirm = false.obs;

    Get.defaultDialog(
      title: 'Hesabımı sil',
      titleStyle: const TextStyle(
        fontWeight: FontWeight.w700,
        color: Colors.redAccent,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Önerilerin, yorumların, listelerin ve tüm hesap bilgilerin '
            'kalıcı olarak silinecek. Bu işlem GERİ ALINAMAZ.',
            style: TextStyle(height: 1.5),
          ),
          const SizedBox(height: AppSpacing.md),
          // Not: Obx yok — TextField reaktif bir değere bağlı değil;
          // onChanged yazdığı canConfirm.value, aşağıdaki buton Obx'ini
          // günceller.
          TextField(
            controller: confirmController,
            autofocus: true,
            onChanged: (v) =>
                canConfirm.value = v.trim().toUpperCase() == 'SİL',
            decoration: const InputDecoration(
              labelText: 'Onaylamak için "SİL" yaz',
              counterText: '',
            ),
            maxLength: 3,
          ),
          const SizedBox(height: AppSpacing.sm),
          Obx(
            () => controller.isBusy.value
                ? const Center(child: CircularProgressIndicator())
                : Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: Get.back,
                        child: const Text('Vazgeç'),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          backgroundColor: canConfirm.value
                              ? Theme.of(context).colorScheme.error
                              : AppColors.surfaceHigh,
                        ),
                        onPressed: canConfirm.value
                            ? () async {
                                Get.back();
                                final ok = await controller.deleteAccount();
                                if (ok) {
                                  Get.offAllNamed(routes.Routes.login);
                                }
                              }
                            : null,
                        child: const Text('Hesabımı sil'),
                      ),
                    ],
                  ),
          ),
        ],
      ),
      barrierDismissible: !controller.isBusy.value,
    );
  }

  // ---- Çıkış ----

  Future<void> _confirmSignOut(BuildContext context) async {
    Get.defaultDialog(
      title: 'Çıkış yap',
      titleStyle: const TextStyle(fontWeight: FontWeight.w700),
      middleText:
          'Oturumun kapatılacak. Tekrar girmek istediğinde '
          'e-posta ve şifrenle giriş yapabilirsin.',
      textCancel: 'Vazgeç',
      textConfirm: 'Çıkış yap',
      confirmTextColor: Colors.white,
      buttonColor: AppColors.primary,
      onConfirm: () async {
        Get.back();
        final ok = await controller.signOut();
        if (ok) Get.offAllNamed(routes.Routes.login);
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Bölüm ve satır bileşenleri
// ---------------------------------------------------------------------------

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          subtitle,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.textMid, height: 1.4),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.field,
            border: Border.all(color: AppColors.outline),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: AppSpacing.lg),
                children[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      secondary: Icon(icon, color: AppColors.textMid),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          color: AppColors.textHigh,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: AppColors.textMid, fontSize: 12),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? Theme.of(context).colorScheme.error : null;
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: color ?? AppColors.textMid),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: color ?? AppColors.textHigh,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: AppColors.textMid, fontSize: 12),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: AppColors.textMid,
      ),
    );
  }
}
