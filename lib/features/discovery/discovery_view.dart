import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../core/controllers/view_state.dart';
import '../../core/utils/tmdb_image.dart';
import '../../data/models/media_summary.dart';
import '../../data/models/media_type.dart';
import 'discovery_controller.dart';

/// Keşif sekmesi: henüz kimse tarafından önerilmemiş film / dizi / kişi adayları.
///
/// - Tür seçimi (Film / Dizi / Kişi) aday havuzunu değiştirir.
/// - Karttaki "İlk öneri" öneri yazma akışını açar; önerilince kart listeden çıkar.
/// - Karta (postere) tıklamak detay sayfasını açar.
/// - Kartlar azaldıkça arka planda yeni adaylar çekilir ([DiscoveryController.dismiss]).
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
        child: RefreshIndicator(
          onRefresh: _controller.load,
          color: AppColors.primary,
          backgroundColor: AppColors.surface,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              _Header(controller: _controller, wide: wide),
              const SizedBox(height: AppSpacing.md),
              _SearchBar(),
              const SizedBox(height: AppSpacing.md),
              _TypeSelector(controller: _controller),
              const SizedBox(height: AppSpacing.md),
              _buildBody(wide),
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
          return const SizedBox(
            height: 320,
            child: Center(child: CircularProgressIndicator()),
          );
        case ViewState.error:
          return SizedBox(
            height: 320,
            child: Center(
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
            ),
          );
        case ViewState.empty:
          return const SizedBox(
            height: 320,
            child: EmptyPane(),
          );
        case ViewState.success:
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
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

// ---------------------------------------------------------------------------
// Üst blok: başlık + arama + tür seçimi
// ---------------------------------------------------------------------------

class _Header extends StatelessWidget {
  const _Header({required this.controller, required this.wide});

  final DiscoveryController controller;
  final bool wide;

  @override
  Widget build(BuildContext context) => Column(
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
                () => controller.isRefilling.value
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
        ],
      );
}

class _SearchBar extends StatelessWidget {
  const _SearchBar();

  @override
  Widget build(BuildContext context) {
    return TextField(
      readOnly: true,
      onTap: () => Get.toNamed(Routes.search),
      decoration: const InputDecoration(
        hintText: 'Film, dizi ya da kişi ara…',
        prefixIcon: Icon(Icons.search_rounded, color: AppColors.textMid),
      ),
    );
  }
}

class _TypeSelector extends StatelessWidget {
  const _TypeSelector({required this.controller});

  final DiscoveryController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => SegmentedButton<MediaType>(
        segments: const [
          ButtonSegment(value: MediaType.movie, label: Text('Film')),
          ButtonSegment(value: MediaType.tv, label: Text('Dizi')),
          ButtonSegment(value: MediaType.person, label: Text('Kişi')),
        ],
        selected: {controller.type.value},
        onSelectionChanged: (s) => controller.setType(s.first),
        style: const ButtonStyle(visualDensity: VisualDensity.compact),
      ),
    );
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
          SizedBox(height: AppSpacing.sm),
          Text(
            'Aşağı çekerek yeniden dene ya da tür değiştir.',
            style: TextStyle(color: AppColors.textMid),
          ),
        ],
      );
}

// ---------------------------------------------------------------------------
// Aday kartı
// ---------------------------------------------------------------------------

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
          // Postere tıklamak detay sayfasını açar.
          Expanded(
            child: InkWell(
              onTap: () => Get.toNamed(Routes.mediaDetail, arguments: {
                'type': item.mediaType,
                'id': item.id,
                'summary': item,
              }),
              child: poster != null
                  ? Image.network(
                      poster,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          _PosterFallback(isPerson: item.mediaType == MediaType.person),
                    )
                  : _PosterFallback(isPerson: item.mediaType == MediaType.person),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () => Get.toNamed(Routes.mediaDetail, arguments: {
                    'type': item.mediaType,
                    'id': item.id,
                    'summary': item,
                  }),
                  child: Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                if (item.subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
                          // GetX notu: <bool> vermiyoruz; GetPageRoute<dynamic>
                          // döndürdüğü için tipli çağrı cast hatası fırlatır.
                          final shared = await Get.toNamed(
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
  const _PosterFallback({required this.isPerson});

  final bool isPerson;

  @override
  Widget build(BuildContext context) => Container(
        color: AppColors.surfaceHigh,
        alignment: Alignment.center,
        child: Icon(
          isPerson ? Icons.person_outline : Icons.movie_outlined,
          color: AppColors.textMid,
        ),
      );
}
