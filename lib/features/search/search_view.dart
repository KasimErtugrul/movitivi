import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../core/controllers/session_controller.dart';
import '../../core/controllers/view_state.dart';
import '../../core/widgets/view_state_views.dart';
import '../../data/models/media_type.dart';
import '../../data/models/profiles.dart';
import '../media_detail/media_detail_view.dart' show SummaryCard;
import 'media_search_controller.dart';
import 'user_search_controller.dart';

enum SearchMode { content, users }

/// Arama ekranı: iki modlu.
/// - İçerik: TMDB film/dizi/kişi araması.
/// - Kullanıcılar: uygulamadaki kişileri kullanıcı adına göre bul (takip için).
class SearchView extends StatefulWidget {
  const SearchView({super.key});

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  late final MediaSearchController _controller;
  late final UserSearchController _userController;
  late final TextEditingController _text;
  final _scroll = ScrollController();
  final _userScroll = ScrollController();
  final _mode = SearchMode.content.obs;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<MediaSearchController>();
    _userController = Get.find<UserSearchController>();
    _text = TextEditingController(text: _controller.query.value);
    _scroll.addListener(_onScroll);
    _userScroll.addListener(_onUserScroll);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _userScroll.removeListener(_onUserScroll);
    _scroll.dispose();
    _userScroll.dispose();
    _text.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 400) {
      _controller.loadMore();
    }
  }

  void _onUserScroll() {
    if (_userScroll.position.pixels >=
        _userScroll.position.maxScrollExtent - 400) {
      _userController.loadMore();
    }
  }

  void _onQueryChanged(String v) {
    if (_mode.value == SearchMode.users) {
      _userController.query.value = v;
    } else {
      _controller.query.value = v;
    }
  }

  void _clearAll() {
    _text.clear();
    _controller.clear();
    _userController.clear();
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
          onChanged: _onQueryChanged,
          decoration: InputDecoration(
            hintText: 'Film, dizi, kişi ya da kullanıcı ara…',
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: AppColors.textMid,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 10,
            ),
          ),
          textInputAction: TextInputAction.search,
        ),
        actions: [
          Obx(() {
            final empty =
                _controller.query.value.isEmpty &&
                _userController.query.value.isEmpty;
            return empty
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: 'Temizle',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: _clearAll,
                  );
          }),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              0,
            ),
            child: Obx(
              () => SegmentedButton<SearchMode>(
                segments: const [
                  ButtonSegment(
                    value: SearchMode.content,
                    label: Text('İçerik'),
                    icon: Icon(Icons.movie_outlined, size: 18),
                  ),
                  ButtonSegment(
                    value: SearchMode.users,
                    label: Text('Kullanıcılar'),
                    icon: Icon(Icons.person_search_outlined, size: 18),
                  ),
                ],
                selected: {_mode.value},
                onSelectionChanged: (s) => _mode.value = s.first,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
              ),
            ),
          ),
          Expanded(child: _buildBody(wide)),
        ],
      ),
    );
  }

  Widget _buildBody(bool wide) {
    return Obx(() {
      return _mode.value == SearchMode.users
          ? _UsersPane(controller: _userController)
          : _ContentPane(
              controller: _controller,
              scrollController: _scroll,
              wide: wide,
            );
    });
  }
}

// ---------------------------------------------------------------------------
// İçerik arama (TMDB)
// ---------------------------------------------------------------------------

class _ContentPane extends StatelessWidget {
  const _ContentPane({
    required this.controller,
    required this.scrollController,
    required this.wide,
  });

  final MediaSearchController controller;
  final ScrollController scrollController;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _TypeFilter(controller: controller),
        Expanded(
          child: Obx(() {
            switch (controller.state.value) {
              case ViewState.loading:
                return const Center(child: CircularProgressIndicator());
              case ViewState.error:
                return ErrorView(
                  message: controller.errorMessage.value ?? 'Bir sorun oluştu.',
                  onRetry: controller.refreshList,
                );
              case ViewState.empty:
                return const EmptySearch();
              case ViewState.success:
                final results = controller.visible;
                return GridView.builder(
                  controller: scrollController,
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
                      badge: controller.isShared(item) ? 'Önerilmiş' : null,
                      onTap: () => Get.toNamed(
                        Routes.mediaDetail,
                        arguments: {
                          'type': item.mediaType,
                          'id': item.id,
                          'summary': item,
                        },
                      ),
                    );
                  },
                );
            }
          }),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Kullanıcı arama (uygulama içi)
// ---------------------------------------------------------------------------

class _UsersPane extends StatelessWidget {
  const _UsersPane({required this.controller});

  final UserSearchController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      switch (controller.state.value) {
        case ViewState.loading:
          return const Center(child: CircularProgressIndicator());
        case ViewState.error:
          return ErrorView(
            message: controller.errorMessage.value ?? 'Bir sorun oluştu.',
            onRetry: controller.refreshList,
          );
        case ViewState.empty:
          return Obx(() {
            if (controller.query.value.trim().isEmpty) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.person_search_outlined,
                      size: 56,
                      color: AppColors.textMid,
                    ),
                    SizedBox(height: AppSpacing.md),
                    Text('Bir kullanıcı adı ara'),
                  ],
                ),
              );
            }
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.sentiment_dissatisfied_rounded,
                    size: 56,
                    color: AppColors.textMid,
                  ),
                  SizedBox(height: AppSpacing.md),
                  Text('Kullanıcı bulunamadı'),
                ],
              ),
            );
          });
        case ViewState.success:
          final items = controller.items;
          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, i) =>
                _UserTile(controller: controller, profile: items[i]),
          );
      }
    });
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({required this.controller, required this.profile});

  final UserSearchController controller;
  final PublicProfile profile;

  @override
  Widget build(BuildContext context) {
    final session = Get.find<SessionController>();
    final mine = controller.isMe(profile);

    return Card(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.field),
      child: ListTile(
        onTap: () => Get.toNamed(
          Routes.profile,
          arguments: {'username': profile.username},
        ),
        leading: CircleAvatar(
          backgroundColor: AppColors.surfaceHigh,
          backgroundImage: profile.avatarUrl != null
              ? NetworkImage(profile.avatarUrl!)
              : null,
          child: profile.avatarUrl == null
              ? const Icon(
                  Icons.person_rounded,
                  size: 22,
                  color: AppColors.textMid,
                )
              : null,
        ),
        title: Text(
          profile.displayName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '@${profile.username}',
          style: const TextStyle(color: AppColors.textMid, fontSize: 12),
        ),
        trailing: mine
            ? const Text(
                'Sen',
                style: TextStyle(color: AppColors.textMid, fontSize: 12),
              )
            : Obx(() {
                final following = session.followingIds.contains(profile.id);
                return OutlinedButton(
                  onPressed: () => controller.toggleFollow(profile),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    backgroundColor: following
                        ? AppColors.surface
                        : AppColors.primary,
                    foregroundColor: following
                        ? AppColors.textHigh
                        : Colors.white,
                    side: const BorderSide(color: AppColors.outline),
                  ),
                  child: Text(following ? 'Takiptesin' : 'Takip et'),
                );
              }),
      ),
    );
  }
}

class EmptySearch extends StatelessWidget {
  const EmptySearch({super.key});

  @override
  Widget build(BuildContext context) {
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
          for (final t in const [
            MediaType.movie,
            MediaType.tv,
            MediaType.person,
          ])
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
