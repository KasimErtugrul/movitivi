import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../core/controllers/view_state.dart';
import '../../core/utils/tmdb_image.dart';
import '../../core/widgets/view_state_views.dart';
import '../../data/models/cast_member.dart';
import '../../data/models/genre.dart';
import '../../data/models/lookups.dart';
import '../../data/models/media_summary.dart';
import '../../data/models/media_type.dart';
import 'media_detail_controller.dart';

/// Film / dizi / kişi detay sayfası. Controller'ı etiketle bulur; aynı türde
/// birden çok detay üst üste açılabilir (film -> oyuncu -> film...).
class MediaDetailView extends StatefulWidget {
  const MediaDetailView({super.key});

  @override
  State<MediaDetailView> createState() => _MediaDetailViewState();
}

class _MediaDetailViewState extends State<MediaDetailView> {
  late final MediaDetailController _controller;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments as Map<String, dynamic>;
    final type = args['type'] as MediaType;
    final id = args['id'] as int;
    _controller = Get.find<MediaDetailController>(
      tag: MediaDetailController.tagFor(type, id),
    );
  }

  void _openDetail(MediaType type, int id, {MediaSummary? seed}) {
    if (type == _controller.mediaType && id == _controller.itemId) return;
    Get.toNamed(
      Routes.mediaDetail,
      arguments: {'type': type, 'id': id, 'summary': ?seed},
    );
  }

  Future<void> _openShareFlow() async {
    final ok = await _controller.startRecommend();
    if (!ok) return;
    // GetX notu: <bool> vermiyoruz; GetPageRoute<dynamic> döndürdüğü için
    // tipli çağrı runtime'da "is not a subtype" cast hatası fırlatır.
    final shared = await Get.toNamed(
      Routes.shareFlow,
      arguments: {
        'type': _controller.mediaType,
        'id': _controller.itemId,
        'title': _controller.title,
      },
    );
    if (shared == true) await _controller.reloadShareInfo();
  }

  Future<void> _openTrailer() async {
    final key = _controller.trailerKey.value;
    if (key == null) return;
    final uri = Uri.parse('https://youtu.be/$key');
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      Get.snackbar(
        'Fragman',
        'Fragman linki açılamadı: youtu.be/$key',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Obx(() {
        switch (_controller.state.value) {
          case ViewState.loading:
          case ViewState.empty:
            return const LoadingView();
          case ViewState.error:
            return ErrorView(
              message: _controller.errorMessage.value ?? 'Bir sorun oluştu.',
              onRetry: _controller.load,
            );
          case ViewState.success:
            return _Content(
              controller: _controller,
              onDetail: _openDetail,
              onShareFlow: _openShareFlow,
              onTrailer: _openTrailer,
            );
        }
      }),
    );
  }
}

// ---------------------------------------------------------------------------
// İçerik
// ---------------------------------------------------------------------------

class _Content extends StatelessWidget {
  const _Content({
    required this.controller,
    required this.onDetail,
    required this.onShareFlow,
    required this.onTrailer,
  });

  final MediaDetailController controller;
  final void Function(MediaType type, int id, {MediaSummary? seed}) onDetail;
  final VoidCallback onShareFlow;
  final VoidCallback onTrailer;

  @override
  Widget build(BuildContext context) {
    // Tüm ikincil veriler (cast, credits, trailer) sonradan yüklendiği için
    // bölüm listesini tek bir Obx içinde kuruyoruz.
    return Obx(() {
      final isPerson = controller.mediaType == MediaType.person;

      return CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: isPerson ? 220 : 260,
            backgroundColor: AppColors.background,
            iconTheme: const IconThemeData(color: AppColors.textHigh),
            flexibleSpace: FlexibleSpaceBar(
              background: _Backdrop(controller: controller, isPerson: isPerson),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                isPerson
                    ? _PersonHeader(controller: controller)
                    : _MediaHeader(controller: controller),
                const SizedBox(height: AppSpacing.lg),
                _ActionBar(controller: controller, onShareFlow: onShareFlow),
                const SizedBox(height: AppSpacing.lg),
                ...isPerson
                    ? _personSections(context)
                    : _mediaSections(context),
              ]),
            ),
          ),
        ],
      );
    });
  }

  List<Widget> _personSections(BuildContext context) {
    final overview = controller.overview;
    return [
      if (overview != null && overview.trim().isNotEmpty) ...[
        _Biography(text: overview),
        const SizedBox(height: AppSpacing.lg),
      ],
      if (controller.credits.isNotEmpty) ...[
        const _SectionTitle('Öne çıkan yapımları'),
        const SizedBox(height: AppSpacing.sm),
        _CreditsGrid(controller: controller, onDetail: onDetail),
        const SizedBox(height: AppSpacing.xl),
      ],
    ];
  }

  List<Widget> _mediaSections(BuildContext context) {
    final overview = controller.overview;
    return [
      if (controller.trailerKey.value != null)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: OutlinedButton.icon(
            onPressed: onTrailer,
            icon: const Icon(Icons.play_circle_outline),
            label: const Text('Fragmanı izle'),
          ),
        ),
      if (overview != null && overview.trim().isNotEmpty) ...[
        const _SectionTitle('Özet'),
        const SizedBox(height: AppSpacing.sm),
        Text(
          overview,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: AppColors.textMid, height: 1.6),
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
      if (controller.cast.isNotEmpty) ...[
        const _SectionTitle('Kadro'),
        const SizedBox(height: AppSpacing.sm),
        _CastRow(controller: controller, onDetail: onDetail),
        const SizedBox(height: AppSpacing.xl),
      ],
    ];
  }
}

// ---------------------------------------------------------------------------
// Üst görsel ve başlık blokları
// ---------------------------------------------------------------------------

class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.controller, required this.isPerson});

  final MediaDetailController controller;
  final bool isPerson;

  @override
  Widget build(BuildContext context) {
    final path = isPerson
        ? controller.imagePath
        : (controller.backdropPath ?? controller.imagePath);
    final url = isPerson
        ? TmdbImage.profile(path, size: 'w780')
        : TmdbImage.backdrop(path);

    return Stack(
      fit: StackFit.expand,
      children: [
        if (url != null)
          Image.network(
            url,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            errorBuilder: (_, __, ___) => const _HeaderFallback(),
          )
        else
          const _HeaderFallback(),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, AppColors.background],
              stops: [0.55, 1.0],
            ),
          ),
        ),
      ],
    );
  }
}

class _HeaderFallback extends StatelessWidget {
  const _HeaderFallback();

  @override
  Widget build(BuildContext context) => Container(
    color: AppColors.surfaceHigh,
    alignment: Alignment.center,
    child: const Icon(
      Icons.local_movies_rounded,
      size: 56,
      color: AppColors.textMid,
    ),
  );
}

class _MediaHeader extends StatelessWidget {
  const _MediaHeader({required this.controller});

  final MediaDetailController controller;

  @override
  Widget build(BuildContext context) {
    final film = controller.film.value;
    final show = controller.show.value;

    final meta = <String>[
      if (film?.releaseDate != null) film!.releaseDate!.year.toString(),
      if (show?.firstAirDate != null) show!.firstAirDate!.year.toString(),
      if (film?.runtime != null) _runtime(film!.runtime!),
      if (show?.numberOfSeasons != null) '${show!.numberOfSeasons} sezon',
    ];

    final List<Genre> genres = film?.genres ?? show?.genres ?? const [];
    final vote = film?.voteAverage ?? show?.voteAverage;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          controller.title,
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        if (film?.tagline != null || show?.tagline != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            film?.tagline ?? show!.tagline!,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textMid,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (meta.isNotEmpty)
              Text(
                meta.join(' • '),
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.textMid),
              ),
            if (vote != null)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.star_rounded,
                    size: 18,
                    color: Color(0xFFF5C518),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    vote.toStringAsFixed(1),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textHigh,
                    ),
                  ),
                ],
              ),
          ],
        ),
        if (genres.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final g in genres)
                Chip(
                  label: Text(g.name),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: AppColors.surfaceHigh,
                  labelStyle: const TextStyle(
                    color: AppColors.textMid,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  side: BorderSide.none,
                ),
            ],
          ),
        ],
      ],
    );
  }

  String _runtime(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return h > 0 ? '$h sa $m dk' : '$m dk';
  }
}

class _PersonHeader extends StatelessWidget {
  const _PersonHeader({required this.controller});

  final MediaDetailController controller;

  @override
  Widget build(BuildContext context) {
    final person = controller.person.value;
    final meta = <String>[
      if (person?.knownForDepartment != null) person!.knownForDepartment!,
      if (person?.placeOfBirth != null) person!.placeOfBirth!,
      if (person?.birthday != null) _born(person!.birthday!, person.deathday),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          controller.title,
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        if (meta.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            meta.join(' • '),
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.textMid),
          ),
        ],
      ],
    );
  }

  String _born(DateTime birthday, DateTime? deathday) {
    final b = birthday.year.toString();
    return deathday != null ? '$b – ${deathday.year}' : 'Doğum: $b';
  }
}

// ---------------------------------------------------------------------------
// Aksiyonlar: listeler + öner
// ---------------------------------------------------------------------------

class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.controller, required this.onShareFlow});

  final MediaDetailController controller;
  final VoidCallback onShareFlow;

  @override
  Widget build(BuildContext context) {
    // Kişi için yalnızca "Favoriler"; film/dizi için üç liste.
    final listTypes = controller.mediaType == MediaType.person
        ? [ListType.favorite]
        : ListType.values;

    return Obx(() {
      final share = controller.share.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (controller.canRecommend)
            FilledButton.icon(
              onPressed: onShareFlow,
              icon: const Icon(Icons.add_comment_rounded),
              label: const Text('İlk öneriyi yaz'),
            )
          else
            OutlinedButton.icon(
              onPressed: share != null
                  ? () => Get.toNamed(
                      Routes.comments,
                      arguments: {'shareId': share.shareId},
                    )
                  : null,
              icon: const Icon(Icons.check_circle_outline),
              label: Text(
                share != null ? 'Önerilmiş — paylaşımı gör' : 'Önerilmiş',
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              for (final (i, t) in listTypes.indexed) ...[
                Expanded(
                  child: _ListToggle(controller: controller, list: t),
                ),
                if (i < listTypes.length - 1)
                  const SizedBox(width: AppSpacing.sm),
              ],
            ],
          ),
        ],
      );
    });
  }
}

class _ListToggle extends StatelessWidget {
  const _ListToggle({required this.controller, required this.list});

  final MediaDetailController controller;
  final ListType list;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final selected = controller.memberships.contains(list);
      return OutlinedButton.icon(
        onPressed: () => controller.toggleList(list),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          backgroundColor: selected
              ? AppColors.primarySoft
              : Colors.transparent,
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.outline,
          ),
        ),
        icon: Icon(
          selected ? Icons.check_rounded : Icons.add_rounded,
          size: 18,
          color: selected ? AppColors.primary : AppColors.textMid,
        ),
        label: Text(
          list.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? AppColors.primary : AppColors.textHigh,
          ),
        ),
      );
    });
  }
}

// ---------------------------------------------------------------------------
// Kadro, biyografi, kişi yapımları
// ---------------------------------------------------------------------------

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.w800),
  );
}

class _CastRow extends StatelessWidget {
  const _CastRow({required this.controller, required this.onDetail});

  final MediaDetailController controller;
  final void Function(MediaType type, int id, {MediaSummary? seed}) onDetail;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 190,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: controller.cast.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, i) {
          final member = controller.cast[i];
          return _CastCard(
            member: member,
            onTap: () => onDetail(MediaType.person, member.personId),
          );
        },
      ),
    );
  }
}

class _CastCard extends StatelessWidget {
  const _CastCard({required this.member, required this.onTap});

  final CastMember member;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final url = TmdbImage.profile(member.profilePath);
    const width = 96.0;

    return SizedBox(
      width: width,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.field,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: AppRadius.field,
                child: url != null
                    ? Image.network(
                        url,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const _AvatarFallback(),
                      )
                    : const _AvatarFallback(),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              member.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (member.character != null)
              Text(
                member.character!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.textMid, fontSize: 11),
              ),
          ],
        ),
      ),
    );
  }
}

class _AvatarFallback extends StatelessWidget {
  const _AvatarFallback();

  @override
  Widget build(BuildContext context) => Container(
    color: AppColors.surfaceHigh,
    alignment: Alignment.center,
    child: const Icon(Icons.person_outline, color: AppColors.textMid),
  );
}

class _Biography extends StatefulWidget {
  const _Biography({required this.text});

  final String text;

  @override
  State<_Biography> createState() => _BiographyState();
}

class _BiographyState extends State<_Biography> {
  static const _limit = 420;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final text = widget.text;
    final long = text.length > _limit;
    final shown = !_expanded && long ? '${text.substring(0, _limit)}…' : text;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Biyografi'),
        const SizedBox(height: AppSpacing.sm),
        Text(
          shown,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: AppColors.textMid, height: 1.6),
        ),
        if (long)
          TextButton(
            onPressed: () => setState(() => _expanded = !_expanded),
            child: Text(_expanded ? 'Daha az göster' : 'Devamını gör'),
          ),
      ],
    );
  }
}

class _CreditsGrid extends StatelessWidget {
  const _CreditsGrid({required this.controller, required this.onDetail});

  final MediaDetailController controller;
  final void Function(MediaType type, int id, {MediaSummary? seed}) onDetail;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 840;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: wide ? 300 : 170,
        mainAxisSpacing: AppSpacing.md,
        crossAxisSpacing: AppSpacing.md,
        childAspectRatio: wide ? 0.62 : 0.58,
      ),
      itemCount: controller.credits.length,
      itemBuilder: (context, i) {
        final item = controller.credits[i];
        return SummaryCard(
          item: item,
          onTap: () => onDetail(item.mediaType, item.id, seed: item),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Ortak özet kartı (arama ekranı da kullanır)
// ---------------------------------------------------------------------------

/// Poster + başlık + yıl kartı; keşif/arama/kredi gridlerinde ortak görünüm.
class SummaryCard extends StatelessWidget {
  const SummaryCard({
    super.key,
    required this.item,
    required this.onTap,
    this.badge,
  });

  final MediaSummary item;
  final VoidCallback onTap;
  final String? badge;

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
            child: Stack(
              fit: StackFit.expand,
              children: [
                poster != null
                    ? Image.network(
                        poster,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const _PosterFallback(),
                      )
                    : const _PosterFallback(),
                if (badge != null)
                  Positioned(
                    top: AppSpacing.sm,
                    left: AppSpacing.sm,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badge!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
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
                Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (item.subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.subtitle!,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.textMid),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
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
