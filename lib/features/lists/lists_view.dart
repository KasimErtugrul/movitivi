import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../core/controllers/view_state.dart';
import '../../core/utils/tmdb_image.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/view_state_views.dart';
import '../../data/models/lookups.dart';
import '../../data/models/media_summary.dart';
import '../../data/models/media_type.dart';
import 'lists_controller.dart';

/// Favoriler / İzledim / İzleyeceğim listeleri.
///
/// Ana sekmede kendi listen (`const ListsView()`); rota üzerinden
/// (`const ListsView.asRoute()`) başkasının herkese açık listesi açılır
/// (ListsBinding `{'userId': ...}` argümanını okur).
class ListsView extends StatefulWidget {
  const ListsView({super.key, this.userId, this.asPage = false})
    : assert(
        !asPage || userId == null,
        'asPage modunda userId rota argümanlarından alınır.',
      );

  const ListsView.asRoute({super.key}) : userId = null, asPage = true;

  /// Görüntülenecek kullanıcının id'si; null => kendi listen.
  final String? userId;

  /// true: rota sayfası (AppBar'lı); false: ana sekme içeriği.
  final bool asPage;

  @override
  State<ListsView> createState() => _ListsViewState();
}

class _ListsViewState extends State<ListsView> {
  late final ListsController _controller;
  late final String? _effectiveUserId;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _effectiveUserId = widget.asPage ? _userIdFromArguments() : widget.userId;
    _controller = Get.find<ListsController>(
      tag: ListsController.tagFor(_effectiveUserId),
    );
    _scroll.addListener(_onScroll);
  }

  String? _userIdFromArguments() {
    final args = Get.arguments;
    return args is Map<String, dynamic> ? args['userId'] as String? : null;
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
    final own = _controller.isOwn;
    final title = own ? 'Listelerim' : 'Listeler';

    final content = Scaffold(
      backgroundColor: AppColors.background,
      appBar: widget.asPage ? AppBar(title: Text(title)) : null,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!widget.asPage)
                Text(
                  title,
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              if (!widget.asPage) const SizedBox(height: AppSpacing.md),
              // Liste türü: Favoriler / İzledim / İzleyeceğim
              Obx(
                () => SegmentedButton<ListType>(
                  segments: [
                    for (final t in ListType.values)
                      ButtonSegment(
                        value: t,
                        label: Text(t.label),
                        icon: Icon(_listIcon(t), size: 18),
                      ),
                  ],
                  selected: {_controller.listType.value},
                  onSelectionChanged: (s) => _controller.setList(s.first),
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              // İçerik türü: Film / Dizi / Kişi
              Obx(
                () => Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    for (final t in MediaType.values)
                      ChoiceChip(
                        label: Text(_typeLabel(t)),
                        selected: _controller.mediaType.value == t,
                        onSelected: (_) => _controller.setMediaType(t),
                        selectedColor: AppColors.primarySoft,
                        labelStyle: const TextStyle(color: AppColors.textHigh),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Expanded(child: _buildBody(wide, own)),
            ],
          ),
        ),
      ),
    );

    return content;
  }

  Widget _buildBody(bool wide, bool own) {
    return Obx(() {
      final state = _controller.state.value;
      switch (state) {
        case ViewState.loading:
          return const Center(child: CircularProgressIndicator());
        case ViewState.error:
          return Obx(
            () => Center(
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
                    _controller.errorMessage.value ?? 'Bir sorun oluştu.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  OutlinedButton.icon(
                    onPressed: () => _controller.refreshList(),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Tekrar dene'),
                  ),
                ],
              ),
            ),
          );
        case ViewState.empty:
          return EmptyView(
            title: own
                ? '${_controller.listType.value.label} listen boş'
                : 'Bu liste boş ya da gizli',
            description: own
                ? 'İçerik detay ekranından liste ekleyebilirsin; '
                      'keşif sekmesinde adaylar hazır.'
                : 'Kullanıcı listelerini herkese açık yapmadıysa '
                      'listeler boş görünür.',
            icon: _listIcon(_controller.listType.value),
          );
        case ViewState.success:
          // Aşağı çekince sessiz yenileme: mevcut liste ekranda kalır.
          return RefreshIndicator(
            onRefresh: () => _controller.refreshList(silent: true),
            child: GridView.builder(
              controller: _scroll,
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: wide ? 240 : 160,
                mainAxisSpacing: AppSpacing.md,
                crossAxisSpacing: AppSpacing.md,
                childAspectRatio: wide ? 0.62 : 0.58,
              ),
              itemCount: _controller.items.length,
              itemBuilder: (context, i) => _ListCard(
                item: _controller.items[i],
                onRemove: own ? _remove : null,
              ),
            ),
          );
      }
    });
  }

  void _remove(MediaSummary item) {
    Get.defaultDialog(
      title: 'Listeden çıkar',
      titleStyle: const TextStyle(fontWeight: FontWeight.w700),
      middleText:
          '"${item.title}" ${_typeLabel(item.mediaType).toLowerCase()} '
          '${_controller.listType.value.label} listenden çıkarılsın mı?',
      textCancel: 'Vazgeç',
      textConfirm: 'Çıkar',
      confirmTextColor: Colors.white,
      buttonColor: AppColors.primary,
      onConfirm: () {
        Get.back();
        _controller.remove(item);
      },
    );
  }

  IconData _listIcon(ListType t) => switch (t) {
    ListType.favorite => Icons.favorite_outline,
    ListType.watched => Icons.visibility_outlined,
    ListType.watchlist => Icons.bookmark_outline,
  };

  String _typeLabel(MediaType t) => switch (t) {
    MediaType.movie => 'Film',
    MediaType.tv => 'Dizi',
    MediaType.person => 'Kişi',
  };
}

class _ListCard extends StatelessWidget {
  const _ListCard({required this.item, required this.onRemove});

  final MediaSummary item;

  /// Sadece kendi listesinde null değil; başkasının listesinde çıkarma yok.
  final ValueChanged<MediaSummary>? onRemove;

  @override
  Widget build(BuildContext context) {
    final poster = TmdbImage.poster(item.imagePath, size: 'w342');

    return Card(
      color: AppColors.surface,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.card),
      child: InkWell(
        onTap: () => Get.toNamed(
          Routes.mediaDetail,
          arguments: {'type': item.mediaType, 'id': item.id, 'summary': item},
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            poster != null
                ? AppImage(
                    url: poster,
                    fit: BoxFit.cover,
                    fallback: const _PosterFallback(),
                  )
                : const _PosterFallback(),
            // Alt gradyan + başlık
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Colors.black87, Colors.transparent],
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (item.subtitle != null)
                      Text(
                        item.subtitle!,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (onRemove != null)
              Positioned(
                top: 4,
                right: 4,
                child: IconButton(
                  tooltip: 'Listeden çıkar',
                  icon: const Icon(
                    Icons.remove_circle_outline,
                    size: 20,
                    color: Colors.white70,
                  ),
                  onPressed: () => onRemove!(item),
                ),
              ),
          ],
        ),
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
