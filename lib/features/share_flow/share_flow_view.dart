import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import 'share_flow_controller.dart';

/// Öner akışı: etiket (mood) -> yazı türü -> metin -> paylaş.
/// En az 150 karakter zorunluluğu hem burada hem repository/DB'de var.
class ShareFlowView extends StatefulWidget {
  const ShareFlowView({super.key});

  @override
  State<ShareFlowView> createState() => _ShareFlowViewState();
}

class _ShareFlowViewState extends State<ShareFlowView> {
  late final ShareFlowController _controller;
  final _text = TextEditingController();

  /// Başarı sonrası kapanışın yalnızca bir kez planlandığını güvenceye alır.
  bool _closeScheduled = false;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<ShareFlowController>();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        // Son adımda geri = önceki adım; ilk adımda çık.
        return !_controller.back();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Öner Paylaş'),
          actions: [
            IconButton(
              tooltip: 'Vazgeç',
              icon: const Icon(Icons.close_rounded),
              onPressed: () => Get.back<bool>(result: false),
            ),
          ],
        ),
        body: SafeArea(
          child: Obx(() {
            if (_controller.isLoadingLookups.value) {
              return const Center(child: CircularProgressIndicator());
            }
            if (_controller.createdShareId.value != null) {
              // Paylaşım başarılı; build sırasında navigasyon yapmayalım,
              // postFrameCallback ile kapat.
              //
              // ÖNEMLİ SIRA: önce Get.back, sonra snackbar. GetX'in
              // uyumluluk davranışı gereği Get.back(), açık bir snackbar
              // gördüğünde sayfa yerine snackbar'ı kapatıp döner
              // (extension_navigation.dart: isSnackbarOpen → closeCurrentSnackbar
              // + return). Snackbar önce gösterilirse sayfa tam ekran
              // spinner'da kalır (sonsuz dönen ekran hatası).
              if (!_closeScheduled) {
                _closeScheduled = true;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  Get.back<bool>(result: true);
                  try {
                    Get.snackbar('Paylaşıldı',
                        'Önerin akışa eklendi, ilk yorumlar gelsin!',
                        snackPosition: SnackPosition.BOTTOM);
                  } catch (_) {
                    // Overlay kapanırken snackbar gösterilemezse sessizce geç;
                    // sayfa zaten kapandı.
                  }
                });
              }
              return const Center(child: CircularProgressIndicator());
            }
            if (_controller.alreadyShared.value) {
              return _AlreadySharedPane(controller: _controller);
            }
            return _buildStep();
          }),
        ),
      ),
    );
  }

  Widget _buildStep() {
    return Column(
      children: [
        _StepIndicator(controller: _controller),
        const Divider(height: 1),
        Expanded(
          child: Obx(() {
            switch (_controller.step.value) {
              case ShareStep.mood:
                return _MoodStep(controller: _controller);
              case ShareStep.type:
                return _TypeStep(controller: _controller);
              case ShareStep.write:
                return _WriteStep(controller: _controller, text: _text);
            }
          }),
        ),
        _BottomBar(controller: _controller, text: _text),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Adım göstergesi + içerik başlığı
// ---------------------------------------------------------------------------

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.controller});

  final ShareFlowController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (controller.title.isNotEmpty)
            Text(
              controller.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          const SizedBox(height: AppSpacing.md),
          Obx(() {
            final step = controller.step.value;
            return Row(
              children: [
                _step(1, 'Etiket', step.index >= 0),
                _line(step.index >= 1),
                _step(2, 'Tür', step.index >= 1),
                _line(step.index >= 2),
                _step(3, 'Yaz', step.index >= 2),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _step(int n, String label, bool active) => Column(
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: active ? AppColors.primary : AppColors.surfaceHigh,
            child: Text(
              '$n',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: active ? Colors.white : AppColors.textMid,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(fontSize: 11, color: AppColors.textMid)),
        ],
      );

  Widget _line(bool active) => Expanded(
        child: Container(
          height: 2,
          margin: const EdgeInsets.only(bottom: 16),
          color: active ? AppColors.primary : AppColors.surfaceHigh,
        ),
      );
}

// ---------------------------------------------------------------------------
// 1. Adım: etiket (mood)
// ---------------------------------------------------------------------------

class _MoodStep extends StatelessWidget {
  const _MoodStep({required this.controller});

  final ShareFlowController controller;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Bu içeriği hangi etiketle öneriyorsun?',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: AppSpacing.md),
          Obx(() => Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final m in controller.moods)
                    ChoiceChip(
                      label: Text(m.label),
                      selected: controller.selectedMood.value?.id == m.id,
                      onSelected: (_) => controller.selectMood(m),
                      selectedColor: AppColors.primarySoft,
                      labelStyle: const TextStyle(color: AppColors.textHigh),
                    ),
                ],
              )),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 2. Adım: yazı türü
// ---------------------------------------------------------------------------

class _TypeStep extends StatelessWidget {
  const _TypeStep({required this.controller});

  final ShareFlowController controller;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Yazın ne tür bir yazı?',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: AppSpacing.md),
          Obx(() => Column(
                children: [
                  for (final t in controller.shareTypes)
                    RadioListTile<int>(
                      value: t.id,
                      groupValue: controller.selectedType.value?.id,
                      onChanged: (_) => controller.selectType(t),
                      title: Text(t.label),
                      activeColor: AppColors.primary,
                    ),
                ],
              )),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 3. Adım: metin
// ---------------------------------------------------------------------------

class _WriteStep extends StatelessWidget {
  const _WriteStep({required this.controller, required this.text});

  final ShareFlowController controller;
  final TextEditingController text;

  @override
  Widget build(BuildContext context) {
    // Controller metni arayüze yansıt (geri gelince korunur).
    if (text.text != controller.text.value) {
      text
        .value = text.value.copyWith(
          text: controller.text.value,
          selection: TextSelection.collapsed(
              offset: controller.text.value.length),
        );
      }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: text,
            minLines: 6,
            maxLines: 12,
            maxLength: ShareFlowController.maxLength,
            autofocus: true,
            onChanged: controller.setText,
            decoration: const InputDecoration(
              hintText: 'Neden izlenmeli? Ne hissettirdi? En az 150 '
                  'karakter yaz ki önerin akışta öne çıksın...',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Obx(() {
            final remaining = controller.remainingToMin;
            final count = controller.charCount;
            return Text(
              remaining > 0
                  ? 'En az $remaining karakter daha yaz ($count/150)'
                  : '$count karakter',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color:
                      remaining > 0 ? AppColors.textMid : AppColors.primary),
            );
          }),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Alt bar: Geri / İleri / Paylaş
// ---------------------------------------------------------------------------

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.controller, required this.text});

  final ShareFlowController controller;
  final TextEditingController text;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final step = controller.step.value;
      final canGoNext = controller.canGoNext;
      final busy = controller.isBusy.value;

      final isLast = step == ShareStep.write;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              // Row, flex'siz çocuklara sonsuz genişlik verir; temadaki
              // minimumSize genişliği sonsuz (Size.fromHeight) olduğu için
              // buton burada Flexible'siz layout'u patlatır ve tüm kademe
              // çizilemez (boş ekran hatası).
              Flexible(
                child: OutlinedButton(
                  onPressed: () {
                    if (!controller.back()) Get.back<bool>(result: false);
                  },
                  child: const Text('Geri'),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: FilledButton(
                  // canGoNext: adım tamamlanmadan İleri/Paylaş pasif.
                  onPressed: busy || !canGoNext
                      ? null
                      : isLast
                          ? () => controller.submit()
                          : () => controller.next(),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size(0, 48),
                  ),
                  child: busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : Text(isLast ? 'Paylaş' : 'İleri'),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

// ---------------------------------------------------------------------------
// Zaten önerilmiş
// ---------------------------------------------------------------------------

class _AlreadySharedPane extends StatelessWidget {
  const _AlreadySharedPane({required this.controller});

  final ShareFlowController controller;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.info_outline,
                  size: 56, color: AppColors.textMid),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Bu içerik zaten önerilmiş',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.sm),
              const Text(
                'Her içerikten yalnızca bir öneri yapılabilir. '
                'Yorumlarını mevcut önerinin altına yazabilirsin.',
                textAlign: TextAlign.center,
                style: TextStyle(height: 1.5),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: () => Get.back<bool>(result: false),
                child: const Text('Tamam'),
              ),
            ],
          ),
        ),
      );
}
