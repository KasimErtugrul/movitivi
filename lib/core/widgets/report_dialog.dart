import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';

/// Bildirme diyaloğu: hazır gerekçeler + serbest metin.
/// Kullanıcı onaylarsa (gerekçe metni, serbest metin) döner;
/// vazgeçerse null döner. Rapor tabloları append-only olduğundan
/// gerekçe kaydettikten sonra düzenlenemez.
class ReportDialogResult {
  const ReportDialogResult(this.reason);
  final String? reason;
}

const _quickReasons = <String>[
  'Spam veya reklam',
  'Hakaret / nefret söylemi',
  'Uygunsuz içerik',
  'Yanıltıcı bilgi',
];

/// [title]: neyin bildirildiği (ör. 'Paylaşımı bildir', 'Yorumu bildir').
Future<String?> showReportDialog(
  BuildContext context, {
  required String title,
}) async {
  String? selected;
  final freeText = TextEditingController();

  final result = await Get.defaultDialog<ReportDialogResult>(
    title: title,
    titleStyle: const TextStyle(fontWeight: FontWeight.w700),
    content: StatefulBuilder(
      builder: (context, setState) => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioGroup<String>(
              groupValue: selected,
              onChanged: (v) => setState(() => selected = v),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final r in _quickReasons)
                    RadioListTile<String>(
                      value: r,
                      title: Text(r, style: const TextStyle(fontSize: 14)),
                      dense: true,
                      activeColor: AppColors.primary,
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: freeText,
              maxLines: 3,
              maxLength: 500,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'İstersen ayrıntı yaz (isteğe bağlı)',
                counterText: '',
              ),
            ),
          ],
        ),
      ),
    ),
    textCancel: 'Vazgeç',
    textConfirm: 'Bildir',
    confirmTextColor: Colors.white,
    buttonColor: AppColors.primary,
    onCancel: () => Get.back(result: null),
    onConfirm: () {
      final detail = freeText.text.trim();
      if (selected == null && detail.isEmpty) {
        Get.snackbar(
          'Gerekçe gerekli',
          'Devam etmek için bir gerekçe seç ya da ayrıntı yaz.',
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }
      final out = (selected != null && detail.isNotEmpty)
          ? '$selected — $detail'
          : (selected ?? detail);
      Get.back(result: ReportDialogResult(out));
    },
  );

  return result?.reason;
}
