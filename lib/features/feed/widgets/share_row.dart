import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/utils/tmdb_image.dart';
import '../../../core/widgets/app_image.dart';
import '../../../data/models/feed_item.dart';

/// Ana sayfa vitrin sıraları için yatay kaydırmalı bölüm.
///
/// Başlık + açıklama + yatay poster kartları; kartlara dokununca paylaşımın
/// yorum ekranı açılır (detaya oradan devam edilir).
class ShareRow extends StatelessWidget {
  const ShareRow({
    super.key,
    required this.title,
    required this.items,
    this.subtitle,
    this.icon = Icons.local_movies_outlined,
    this.emptyText,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final List<FeedItem> items;

  /// Liste boşsa bölüm hiç render edilmez; [emptyText] yalnızca bilgi amaçlı
  /// (ör. takip sırasında) tutulur — boşken bölüm gizlenir.
  final String? emptyText;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: [
                Icon(icon, size: 20, color: AppColors.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.textMid),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 240,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
              itemBuilder: (context, i) => SharePosterCard(item: items[i]),
            ),
          ),
        ],
      ),
    );
  }
}

/// Vitrin kartı: dikey poster + alt gradyan üzerinde başlık, mood etiketi
/// ve katılma sayısı. Akış kartının kompakt kardeşidir.
class SharePosterCard extends StatelessWidget {
  const SharePosterCard({super.key, required this.item});

  final FeedItem item;

  @override
  Widget build(BuildContext context) {
    final poster = TmdbImage.poster(item.imagePath, size: 'w342');
    final mood = item.mood;

    return InkWell(
      onTap: () => Get.toNamed(
        Routes.comments,
        arguments: {'shareId': item.shareId},
      ),
      borderRadius: AppRadius.card,
      child: Container(
        width: 140,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.card,
          border: Border.all(color: AppColors.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  poster != null
                      ? AppImage(
                         url: poster,
                          memCacheWidth: 420,
                          fallback: const _PosterFallback(),
                        )
                      : const _PosterFallback(),
                  // Alt gradyan: başlık okunur kalsın.
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.center,
                        colors: [Colors.black87, Colors.transparent],
                      ),
                    ),
                  ),
                  Positioned(
                    left: AppSpacing.sm,
                    right: AppSpacing.sm,
                    bottom: AppSpacing.sm,
                    child: Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (mood.isNotEmpty)
                    _MoodChip(label: mood)
                  else
                    const SizedBox(height: 20),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      const Icon(
                        Icons.how_to_vote_outlined,
                        size: 13,
                        color: AppColors.textMid,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${item.agreementCount}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMid,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Expanded(
                        child: Text(
                          '@${item.username}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textMid,
                          ),
                        ),
                      ),
                    ],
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

class _MoodChip extends StatelessWidget {
  const _MoodChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 10.5,
          color: AppColors.textHigh,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _PosterFallback extends StatelessWidget {
  const _PosterFallback();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.surfaceHigh,
      child: Center(
        child: Icon(
          Icons.local_movies_outlined,
          color: AppColors.textMid,
          size: 32,
        ),
      ),
    );
  }
}
