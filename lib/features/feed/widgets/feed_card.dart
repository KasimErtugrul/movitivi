import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme.dart';
import '../../../core/utils/tmdb_image.dart';
import '../../../data/models/feed_item.dart';

/// Akış kartı: poster + yazar + içerik + "katılıyorum" ve yorum sayaçları.
/// Yorum butonu ve menü aksiyonları üst katmandan gelir ([onOpenComments],
/// [onReport], [onDeleteOwn]).
class FeedCard extends StatelessWidget {
  const FeedCard({
    super.key,
    required this.item,
    required this.isMine,
    required this.onToggleAgreement,
    this.onOpenComments,
    this.onOpenProfile,
    this.onReport,
    this.onDeleteOwn,
  });

  final FeedItem item;
  final bool isMine;
  final VoidCallback onToggleAgreement;
  final VoidCallback? onOpenComments;
  final VoidCallback? onOpenProfile;
  final VoidCallback? onReport;
  final VoidCallback? onDeleteOwn;

  @override
  Widget build(BuildContext context) {
    final poster = TmdbImage.poster(item.imagePath, size: 'w154');

    return Card(
      color: AppColors.surface,
      elevation: 0,
      margin: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      shape: RoundedRectangleBorder(borderRadius: AppRadius.card),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Yazar satırı
            InkWell(
              onTap: onOpenProfile,
              borderRadius: AppRadius.field,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.surfaceHigh,
                    backgroundImage: (item.avatarUrl != null)
                        ? NetworkImage(item.avatarUrl!)
                        : null,
                    child: item.avatarUrl == null
                        ? const Icon(Icons.person_rounded,
                            size: 18, color: AppColors.textMid)
                        : null,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      item.authorName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (isMine && onDeleteOwn != null)
                    IconButton(
                      tooltip: 'Paylaşımını sil',
                      icon: const Icon(Icons.delete_outline, size: 20),
                      color: AppColors.textMid,
                      onPressed: () => _confirmDelete(context),
                    )
                  else if (onReport != null)
                    IconButton(
                      tooltip: 'Bildir',
                      icon: const Icon(Icons.flag_outlined, size: 20),
                      color: AppColors.textMid,
                      onPressed: onReport,
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            // İçerik: poster + başlık + etiketler
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: poster != null
                      ? Image.network(
                          poster,
                          width: 72,
                          height: 108,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const _PosterPlaceholder(),
                        )
                      : const _PosterPlaceholder(),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          _Chip(label: item.shareType, icon: Icons.local_movies_outlined),
                          _Chip(label: item.mood, icon: Icons.mood_rounded),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            // Kullanıcı yazısı
            Text(
              item.comment,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(height: 1.5),
            ),
            const SizedBox(height: AppSpacing.md),
            // Alt bar: katılma + yorumlar + tarih
            Row(
              children: [
                _AgreeButton(
                  agreed: item.agreedByMe,
                  count: item.agreementCount,
                  onTap: onToggleAgreement,
                ),
                const SizedBox(width: AppSpacing.md),
                TextButton.icon(
                  onPressed: onOpenComments,
                  icon: const Icon(Icons.comment_outlined, size: 18),
                  label: Text('${item.commentCount}'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textMid,
                  ),
                ),
                const Spacer(),
                Text(
                  _dateLabel,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppColors.textMid),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String get _dateLabel {
    final d = item.createdAt.toLocal();
    return '${d.day}.${d.month}.${d.year}';
  }

  void _confirmDelete(BuildContext context) {
    Get.defaultDialog(
      title: 'Paylaşımı sil',
      titleStyle: const TextStyle(fontWeight: FontWeight.w700),
      middleText:
          'Bu paylaşımını silmek istediğinden emin misin? Bu işlem geri alınamaz.',
      textCancel: 'Vazgeç',
      textConfirm: 'Sil',
      confirmTextColor: Colors.white,
      buttonColor: AppColors.primary,
      onConfirm: () {
        Get.back();
        onDeleteOwn?.call();
      },
    );
  }
}

class _PosterPlaceholder extends StatelessWidget {
  const _PosterPlaceholder();

  @override
  Widget build(BuildContext context) => Container(
        width: 72,
        height: 108,
        color: AppColors.surfaceHigh,
        child: const Icon(Icons.movie_outlined, color: AppColors.textMid),
      );
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    if (label.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.primary),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _AgreeButton extends StatelessWidget {
  const _AgreeButton({
    required this.agreed,
    required this.count,
    required this.onTap,
  });

  final bool agreed;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => FilledButton.tonalIcon(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 36),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          backgroundColor:
              agreed ? AppColors.primarySoft : AppColors.surfaceHigh,
          foregroundColor: agreed ? AppColors.primary : AppColors.textMid,
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        icon: Icon(agreed ? Icons.thumb_up : Icons.thumb_up_outlined, size: 16),
        label: Text('$count'),
      );
}
