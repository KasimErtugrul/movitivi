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
import 'widgets/feed_card.dart';

/// Ana akış: herkes / takip ettiklerim sekmeleri + tür filtresi.
/// Liste sonuna yaklaşınca otomatik sonraki sayfa yüklenir.
class FeedView extends StatefulWidget {
  const FeedView({super.key});

  @override
  State<FeedView> createState() => _FeedViewState();
}

class _FeedViewState extends State<FeedView> {
  late final FeedController _controller;
  late final SessionController _session;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller = Get.find<FeedController>();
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
    final wide = MediaQuery.sizeOf(context).width >= 840;

    return RefreshIndicator(
      onRefresh: () => _controller.refreshList(silent: true),
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: _Header(controller: _controller, wide: wide),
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

class _Header extends StatelessWidget {
  const _Header({required this.controller, required this.wide});

  final FeedController controller;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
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
                // Geniş ekranda filtre başlığın yanında.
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
          // Sekmeler: herkes / takip ettiklerim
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
