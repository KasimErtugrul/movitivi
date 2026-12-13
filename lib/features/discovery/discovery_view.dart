import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../core/controllers/view_state.dart';
import '../../core/utils/tmdb_image.dart';
import '../../data/models/media_summary.dart';
import '../../data/models/media_type.dart';
import 'discovery_controller.dart';

/// "Henüz önerilmemiş içerik": az bilinen adaylar burada döner.
/// Kartı geçebilirsin ([DiscoveryController.dismiss]); öneri yazma akışı
/// share_flow ekranına bağlanacak — şimdilik kart tıklaması bilgi verir.
class DiscoveryView extends StatefulWidget {
  const DiscoveryView({super.key});

  @override
  State<DiscoveryView> createState() => _DiscoveryViewState();
}

class _DiscoveryViewState extends State<DiscoveryView> {
  late final DiscoveryController _controller;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<DiscoveryController>();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 840;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Keşif',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  Obx(
                    () => _controller.isRefilling.value
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Kimse tarafından önerilmemiş film ve dizileri keşfet.',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: AppColors.textMid),
              ),
              const SizedBox(height: AppSpacing.md),
              // Tür seçimi
              Obx(
                () => SegmentedButton<MediaType>(
                  segments: const [
                    ButtonSegment(
                        value: MediaType.movie, label: Text('Film')),
                    ButtonSegment(
                        value: MediaType.tv, label: Text('Dizi')),
                    ButtonSegment(
                        value: MediaType.person, label: Text('Kişi')),
                  ],
                  selected: {_controller.type.value},
                  onSelectionChanged: (s) => _controller.setType(s.first),
                  style: const ButtonStyle(
                      visualDensity: VisualDensity.compact),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              // Liste
              Expanded(child: _buildBody(wide)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(bool wide) {
    return Obx(() {
      final state = _controller.state.value;
      switch (state) {
        case ViewState.loading:
          return const Center(child: CircularProgressIndicator());
        case ViewState.error:
          return Obx(() => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline,
                        size: 48, color: Theme.of(context).colorScheme.error),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      _controller.errorMessage.value ?? 'Bir sorun oluştu.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    OutlinedButton.icon(
                      onPressed: _controller.load,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Tekrar dene'),
                    ),
                  ],
                ),
              ));
        case ViewState.empty:
          return const Center(
            child: EmptyPane(),
          );
        case ViewState.success:
          return GridView.builder(
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: wide ? 300 : 170,
              mainAxisSpacing: AppSpacing.md,
              crossAxisSpacing: AppSpacing.md,
              childAspectRatio: wide ? 0.62 : 0.58,
            ),
            itemCount: _controller.items.length,
            itemBuilder: (context, i) =>
                _DiscoveryCard(item: _controller.items[i]),
          );
      }
    });
  }
}

class EmptyPane extends StatelessWidget {
  const EmptyPane({super.key});

  @override
  Widget build(BuildContext context) => const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.explore_off_outlined, size: 56, color: AppColors.textMid),
          SizedBox(height: AppSpacing.md),
          Text('Şimdilik gösterilecek aday yok'),
        ],
      );
}

class _DiscoveryCard extends StatelessWidget {
  const _DiscoveryCard({required this.item});

  final MediaSummary item;

  @override
  Widget build(BuildContext context) {
    final poster = TmdbImage.poster(item.imagePath, size: 'w342');

    return Card(
      color: AppColors.surface,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.card),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: poster != null
                ? Image.network(
                    poster,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const _PosterFallback(),
                  )
                : const _PosterFallback(),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (item.subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.subtitle!,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: AppColors.textMid),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonal(
                        onPressed: () async {
                          final shared = await Get.toNamed<bool>(
                            Routes.shareFlow,
                            arguments: {
                              'type': item.mediaType,
                              'id': item.id,
                              'title': item.title,
                            },
                          );
                          if (shared == true) _dismiss();
                        },
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          backgroundColor: AppColors.primarySoft,
                          foregroundColor: AppColors.primary,
                          textStyle: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                        child: const Text('İlk öneri'),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Geç',
                      icon: const Icon(Icons.skip_next_rounded,
                          size: 20, color: AppColors.textMid),
                      onPressed: () => _dismiss(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _dismiss() {
    final c = Get.find<DiscoveryController>();
    c.dismiss(item);
  }
}

class _PosterFallback extends StatelessWidget {
  const _PosterFallback();

  @override
  Widget build(BuildContext context) => Container(
        color: AppColors.surfaceHigh,
        alignment: Alignment.center,
        child: const Icon(Icons.movie_outlined, color: AppColors.textMid),
      );
}
