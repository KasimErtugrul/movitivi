import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../core/controllers/view_state.dart';
import '../../data/models/media_type.dart';
import '../media_detail/media_detail_view.dart' show SummaryCard;
import 'media_search_controller.dart';

/// Film / dizi / kişi arama ekranı. Keşif sekmesindeki arama çubuğundan açılır.
class SearchView extends StatefulWidget {
  const SearchView({super.key});

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  late final MediaSearchController _controller;
  late final TextEditingController _text;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller = Get.find<MediaSearchController>();
    _text = TextEditingController(text: _controller.query.value);
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    _text.dispose();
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

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: TextField(
          controller: _text,
          autofocus: true,
          onChanged: (v) => _controller.query.value = v,
          decoration: InputDecoration(
            hintText: 'Film, dizi ya da kişi ara…',
            prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textMid),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
          textInputAction: TextInputAction.search,
        ),
        actions: [
          Obx(() => _controller.query.value.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: 'Temizle',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () {
                    _text.clear();
                    _controller.clear();
                  },
                )),
        ],
      ),
      body: Column(
        children: [
          _TypeFilter(controller: _controller),
          Expanded(child: _buildBody(wide)),
        ],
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
          return Center(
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
              ],
            ),
          );
        case ViewState.empty:
          return EmptySearch(controller: _controller);
        case ViewState.success:
          final results = _controller.visible;
          return GridView.builder(
            controller: _scroll,
            padding: const EdgeInsets.all(AppSpacing.lg),
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: wide ? 300 : 170,
              mainAxisSpacing: AppSpacing.md,
              crossAxisSpacing: AppSpacing.md,
              childAspectRatio: wide ? 0.62 : 0.58,
            ),
            itemCount: results.length,
            itemBuilder: (context, i) {
              final item = results[i];
              return SummaryCard(
                item: item,
                badge: _controller.isShared(item) ? 'Önerilmiş' : null,
                onTap: () => Get.toNamed(Routes.mediaDetail, arguments: {
                  'type': item.mediaType,
                  'id': item.id,
                  'summary': item,
                }),
              );
            },
          );
      }
    });
  }
}

class EmptySearch extends StatelessWidget {
  const EmptySearch({super.key, required this.controller});

  final MediaSearchController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.query.value.trim().isEmpty) {
        return const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.search_rounded, size: 56, color: AppColors.textMid),
              SizedBox(height: AppSpacing.md),
              Text('Bir film, dizi ya da kişi ara'),
            ],
          ),
        );
      }
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.sentiment_dissatisfied_rounded,
                size: 56, color: AppColors.textMid),
            SizedBox(height: AppSpacing.md),
            Text('Sonuç bulunamadı'),
            SizedBox(height: AppSpacing.sm),
            Text(
              'Yazımı kontrol edip tekrar dene.',
              style: TextStyle(color: AppColors.textMid),
            ),
          ],
        ),
      );
    });
  }
}

class _TypeFilter extends StatelessWidget {
  const _TypeFilter({required this.controller});

  final MediaSearchController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Wrap(
        spacing: AppSpacing.sm,
        children: [
          ChoiceChip(
            label: const Text('Tümü'),
            selected: controller.typeFilter.value == null,
            onSelected: (_) => controller.setTypeFilter(null),
            selectedColor: AppColors.primarySoft,
            labelStyle: const TextStyle(color: AppColors.textHigh),
          ),
          for (final t in const [MediaType.movie, MediaType.tv, MediaType.person])
            ChoiceChip(
              label: Text(t.label),
              selected: controller.typeFilter.value == t,
              onSelected: (_) => controller.setTypeFilter(t),
              selectedColor: AppColors.primarySoft,
              labelStyle: const TextStyle(color: AppColors.textHigh),
            ),
        ],
      ),
    );
  }
}
