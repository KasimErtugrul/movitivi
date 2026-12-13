import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../core/controllers/session_controller.dart';
import '../../core/controllers/view_state.dart';
import '../../core/widgets/report_dialog.dart';
import '../../core/widgets/view_state_views.dart';
import '../../data/models/feed_item.dart';
import '../../data/models/media_type.dart';
import 'feed_controller.dart';
import 'home_rows_controller.dart';
import 'widgets/feed_card.dart';
import 'widgets/share_row.dart';

/// Ana sayfa: vitrin + akış.
///
/// Vitrin (kaanintavsiyesi esintili küratörlü düzen): tagline'lı hero alanı,
/// "Modunu Seç" mood çipleri ve yatay sıralar (Tazeler / Çok Katılınanlar /
/// Çok Yorumlananlar / Takip ettiklerin). Altında klasik akış listesi
/// (herkes / takip ettiklerim + tür filtresi) sonsuz sayfalamayla devam eder.
class FeedView extends StatefulWidget {
  const FeedView({super.key});

  @override
  State<FeedView> createState() => _FeedViewState();
}

class _FeedViewState extends State<FeedView> {
  late final FeedController _controller;
  late final HomeRowsController _rows;
  late final SessionController _session;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller = Get.find<FeedController>();
    _rows = Get.find<HomeRowsController>();
    _session = Get.find<SessionController>();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 400) {
      _controller.loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {
        // Vitrin sıraları + akış birlikte tazelenir; mevcut içerik ekranda kalır.
        await Future.wait<dynamic>([
          _rows.load(),
          _controller.refreshList(silent: true),
        ]);
      },
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          const SliverToBoxAdapter(child: _HeroBanner()),
          const SliverToBoxAdapter(child: _MoodSection()),
          const SliverToBoxAdapter(child: _CuratedRows()),
          SliverToBoxAdapter(
            child: _FeedSectionHeader(controller: _controller),
          ),
          _buildList(),
        ],
      ),
    );
  }

  Widget _buildList() {
    return Obx(() {
      final state = _controller.state.value;
      switch (state) {
        case ViewState.loading:
          return const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: CircularProgressIndicator()),
          );
        case ViewState.error:
          return SliverFillRemaining(
            hasScrollBody: false,
            child: _ErrorPane(controller: _controller),
          );
        case ViewState.empty:
          return SliverFillRemaining(
            hasScrollBody: false,
            child: _EmptyPane(controller: _controller),
          );
        case ViewState.success:
          final count = _controller.items.length;
          return SliverPadding(
            padding: const EdgeInsets.only(bottom: AppSpacing.lg),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((context, i) {
                if (i >= count) {
                  return Obx(
                    () => _controller.isLoadingMore.value
                        ? const Padding(
                            padding: EdgeInsets.all(16),
                            child: Center(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : const SizedBox.shrink(),
                  );
                }
                final item = _controller.items[i];
                return FeedCard(
                  item: item,
                  isMine: _session.isMe(item.userId),
                  onToggleAgreement: () => _controller.toggleAgreement(item),
                  onOpenComments: () => Get.toNamed(
                    Routes.comments,
                    arguments: {'shareId': item.shareId},
                  ),
                  onOpenProfile: _session.isMe(item.userId)
                      ? null
                      : () => Get.toNamed(
                          Routes.profile,
                          arguments: {'username': item.username},
                        ),
                  onReport: () => _report(item),
                  onDeleteOwn: () => _controller.deleteOwn(item),
                );
              }, childCount: count + 1),
            ),
          );
      }
    });
  }

  Future<void> _report(FeedItem item) async {
    if (!await _session.ensureLoggedIn()) return;
    if (!mounted) return;
    final reason = await showReportDialog(context, title: 'Paylaşımı bildir');
    if (reason == null) return; // vazgeçildi
    final ok = await _controller.report(item, reason: reason);
    if (ok) {
      Get.snackbar(
        'Bildirildi',
        'Bu içeriği bildirdiğin için teşekkürler.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }
}

// ---------------------------------------------------------------------------
// Vitrin: hero alanı
// ---------------------------------------------------------------------------

class _HeroBanner extends StatelessWidget {
  const _HeroBanner();

  @override
  Widget build(BuildContext context) {
    final rows = Get.find<HomeRowsController>();
    final wide = MediaQuery.sizeOf(context).width >= 840;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          borderRadius: AppRadius.card,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2A1114), Color(0xFF151A23)],
            stops: [0.0, 0.7],
          ),
          border: Border.all(color: AppColors.primarySoft),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.local_movies_rounded,
                  color: AppColors.primary,
                  size: 22,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Movitivi',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Her öneri gerçek bir izleyiciden.',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800, height: 1.25),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Arkadaşların hep aynı filmi mi söylüyor? '
              'Burada insanlar sadece gerçekten izleyip sizi etkileyen '
              'şeyleri önerir — moduna göre seç, katıl, tartış.',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textMid, height: 1.45),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Flexible(
                  child: FilledButton.icon(
                    onPressed: () {
                      final pick = rows.randomShare();
                      if (pick == null) {
                        Get.snackbar(
                          'Rastgele',
                          'Şimdilik seçecek paylaşım yok; '
                              'keşif sekmesinden başlayabilirsin.',
                          snackPosition: SnackPosition.BOTTOM,
                        );
                        return;
                      }
                      Get.toNamed(
                        Routes.comments,
                        arguments: {'shareId': pick.shareId},
                      );
                    },
                    icon: const Icon(Icons.shuffle_rounded, size: 20),
                    label: const Text('Rastgele öneri'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                    ),
                  ),
                ),
                if (!wide) const Spacer(),
                if (wide) const SizedBox(width: AppSpacing.md),
                Flexible(
                  child: Text(
                    'Aşağı kaydır: tazeler, moduna göre öneriler...',
                    maxLines: 2,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.textMid),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Vitrin: "Modunu Seç" mood bölümü
// ---------------------------------------------------------------------------

class _MoodSection extends StatelessWidget {
  const _MoodSection();

  @override
  Widget build(BuildContext context) {
    final rows = Get.find<HomeRowsController>();

    return Obx(() {
      final labels = rows.moodLabels;
      if (labels.isEmpty) return const SizedBox.shrink();

      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                children: [
                  const Icon(
                    Icons.tune_rounded,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    'Modunu Seç',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: 40,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                scrollDirection: Axis.horizontal,
                itemCount: labels.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppSpacing.sm),
                itemBuilder: (context, i) {
                  final label = labels[i];
                  return Obx(() {
                    final selected = rows.selectedMood.value == label;
                    return ChoiceChip(
                      label: Text(label),
                      selected: selected,
                      onSelected: (_) => rows.selectMood(label),
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: selected
                            ? AppColors.onPrimary
                            : AppColors.textMid,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                      backgroundColor: AppColors.surface,
                      side: BorderSide(
                        color: selected ? AppColors.primary : AppColors.outline,
                      ),
                      showCheckmark: false,
                    );
                  });
                },
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            // Seçili mood'un sırası (yükleme ve boş durumlarıyla).
            //
            // ÖNEMLİ: Tüm reaktif okumalar tek Obx içinde yapılır ve
            // `Obx` erken `return` etse bile observable'lar kaydedilmiş olur.
            Obx(() {
              final mood = rows.selectedMood.value;
              final loading = rows.moodRowLoading.value;
              // Liste boş olsa dahi kaydedilsin diye doğrudan `.toList()`
              // çağrısını yapıyoruz; ayrıca `moodRowLength` okuması da
              // (empty durumda) iterasyon yapılmasa bile gözlemci kaydını
              // garanti eder.
              final items = rows.moodRow.toList();
              final moodRowLength = rows.moodRow.length;

              if (mood == null) return const SizedBox.shrink();
              if (loading) {
                return const Padding(
                  padding: EdgeInsets.all(AppSpacing.lg),
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                );
              }
              // moodRowLength değiştiğinde de yeniden çizilsin (boş liste
              // senaryosunda güvenlik ağı).
              if (items.isEmpty && moodRowLength == 0) {
                return ShareRow(
                  title: '"$mood" modundakiler',
                  icon: Icons.mood_rounded,
                  items: const [],
                );
              }
              return ShareRow(
                title: '"$mood" modundakiler',
                icon: Icons.mood_rounded,
                items: items,
              );
            }),
          ],
        ),
      );
    });
  }
}

// ---------------------------------------------------------------------------
// Vitrin: küratörlü yatay sıralar
// ---------------------------------------------------------------------------

class _CuratedRows extends StatelessWidget {
  const _CuratedRows();

  @override
  Widget build(BuildContext context) {
    final rows = Get.find<HomeRowsController>();

    // TÜM reaktif okumaları tek bir Obx içinde ve erken `return`'den
    // ÖNCE yapıyoruz. Aksi halde (örneğin veri henüz boşken)
    // Obx, kapsamında hiç observable bulamayıp "improper use" fırlatıyordu.
    return Obx(() {
      final ready = rows.ready.value;

      // toList() + length: boş liste durumunda dahi RxList'in gözlemci
      // kaydını garanti eder.
      final taze = rows.taze.toList();
      final topAgreed = rows.topAgreed.toList();
      final topCommented = rows.topCommented.toList();
      final fromFollowing = rows.fromFollowing.toList();

      // length okumaları: yukarıdaki toList()'ler boş liste için iterasyon
      // yapmasa bile observation register olsun.
      // ignore: unnecessary_statements
      rows.taze.length;
      // ignore: unnecessary_statements
      rows.topAgreed.length;
      // ignore: unnecessary_statements
      rows.topCommented.length;
      // ignore: unnecessary_statements
      rows.fromFollowing.length;

      if (!ready) {
        return const Padding(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
        );
      }

      return Column(
        children: [
          ShareRow(
            title: 'Tazeler',
            subtitle: 'Az önce önerilenler',
            icon: Icons.fiber_new_outlined,
            items: taze,
          ),
          ShareRow(
            title: 'Çok Katılınanlar',
            subtitle: '"Katılıyorum" sayısı en yüksek öneriler',
            icon: Icons.how_to_vote_outlined,
            items: topAgreed,
          ),
          ShareRow(
            title: 'Çok Yorumlananlar',
            subtitle: 'En çok tartışılan öneriler',
            icon: Icons.forum_outlined,
            items: topCommented,
          ),
          ShareRow(
            title: 'Takip Ettiklerinden',
            subtitle: 'Takip ettiğin kişilerin son önerileri',
            icon: Icons.people_outline,
            items: fromFollowing,
          ),
        ],
      );
    });
  }
}

// ---------------------------------------------------------------------------
// Akış bölümü başlığı + filtreler (mevcut davranış korunur)
// ---------------------------------------------------------------------------

class _FeedSectionHeader extends StatelessWidget {
  const _FeedSectionHeader({required this.controller});

  final FeedController controller;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 840;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Akış',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              if (wide) ...[
                const Icon(
                  Icons.filter_list_rounded,
                  size: 20,
                  color: AppColors.textMid,
                ),
                const SizedBox(width: AppSpacing.sm),
                _MediaFilter(controller: controller),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Obx(
            () => SegmentedButton<FeedTab>(
              segments: const [
                ButtonSegment(
                  value: FeedTab.all,
                  label: Text('Herkes'),
                  icon: Icon(Icons.public_rounded, size: 18),
                ),
                ButtonSegment(
                  value: FeedTab.following,
                  label: Text('Takip ettiklerim'),
                  icon: Icon(Icons.people_outline, size: 18),
                ),
              ],
              selected: {controller.tab.value},
              onSelectionChanged: (s) => controller.setTab(s.first),
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
            ),
          ),
          if (!wide) ...[
            const SizedBox(height: AppSpacing.md),
            _MediaFilter(controller: controller),
          ],
        ],
      ),
    );
  }
}

class _MediaFilter extends StatelessWidget {
  const _MediaFilter({required this.controller});

  final FeedController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Wrap(
        spacing: AppSpacing.sm,
        children: [
          ChoiceChip(
            label: const Text('Tümü'),
            selected: controller.mediaFilter.value == null,
            onSelected: (_) => controller.setMediaFilter(null),
            selectedColor: AppColors.primarySoft,
            labelStyle: const TextStyle(color: AppColors.textHigh),
          ),
          for (final t in const [
            MediaType.movie,
            MediaType.tv,
            MediaType.person,
          ])
            ChoiceChip(
              label: Text(_label(t)),
              selected: controller.mediaFilter.value == t,
              onSelected: (_) => controller.setMediaFilter(t),
              selectedColor: AppColors.primarySoft,
              labelStyle: const TextStyle(color: AppColors.textHigh),
            ),
        ],
      ),
    );
  }

  String _label(MediaType t) => switch (t) {
    MediaType.movie => 'Film',
    MediaType.tv => 'Dizi',
    MediaType.person => 'Kişi',
  };
}

class _ErrorPane extends StatelessWidget {
  const _ErrorPane({required this.controller});

  final FeedController controller;

  @override
  Widget build(BuildContext context) => Obx(
    () => Padding(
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
            controller.errorMessage.value ?? 'Bir sorun oluştu.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton.icon(
            onPressed: controller.refreshList,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Tekrar dene'),
          ),
        ],
      ),
    ),
  );
}

class _EmptyPane extends StatelessWidget {
  const _EmptyPane({required this.controller});

  final FeedController controller;

  @override
  Widget build(BuildContext context) => Obx(() {
    if (controller.tab.value == FeedTab.following && controller.followsNobody) {
      return const EmptyView(
        title: 'Henüz kimseyi takip etmiyorsun',
        description:
            'Arama ekranında "Kullanıcılar" modundan kişiler bulup '
            'takip et; önerileri burada görmeye başla.',
        icon: Icons.people_outline,
      );
    }
    if (controller.mediaFilter.value != null) {
      return const EmptyView(
        title: 'Bu türde öneri yok',
        description: 'Filtreyi değiştirip tekrar dene.',
        icon: Icons.inventory_2_outlined,
      );
    }
    return const EmptyView(
      title: 'Akış şimdilik boş',
      description: 'İlk öneriyi sen paylaşabilirsin!',
      icon: Icons.movie_filter_outlined,
    );
  });
}
