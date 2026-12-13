import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../core/controllers/view_state.dart';
import '../../data/models/profiles.dart';
import 'profile_controller.dart';

/// Takipçiler / takip edilenler listesi.
///
/// Rota argümanları: {'userId': String, 'mode': FollowListMode}
/// (FollowListBinding controller'ı etiketle kaydeder). Herhangi bir satıra
/// dokununca o kullanıcının profiline gidilir.
class FollowListView extends StatefulWidget {
  const FollowListView({super.key});

  @override
  State<FollowListView> createState() => _FollowListViewState();
}

class _FollowListViewState extends State<FollowListView> {
  late final FollowListController _controller;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    final args = Get.arguments as Map<String, dynamic>;
    final userId = args['userId'] as String;
    final mode = args['mode'] as FollowListMode;
    _controller = Get.find<FollowListController>(
      tag: FollowListController.tagFor(userId, mode),
    );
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
    final mode = _controller.mode;
    final isFollowingTab = mode == FollowListMode.following;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(isFollowingTab ? 'Takip edilenler' : 'Takipçiler'),
      ),
      body: Obx(() {
        switch (_controller.state.value) {
          case ViewState.loading:
            return const Center(child: CircularProgressIndicator());
          case ViewState.error:
            return Padding(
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
                    _controller.errorMessage.value ?? 'Bir sorun oluştu.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  OutlinedButton.icon(
                    onPressed: _controller.refreshList,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Tekrar dene'),
                  ),
                ],
              ),
            );
          case ViewState.empty:
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isFollowingTab
                        ? Icons.person_search_outlined
                        : Icons.people_outline,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    isFollowingTab
                        ? 'Henüz kimseyi takip etmiyor.'
                        : 'Henüz takipçisi yok.',
                  ),
                ],
              ),
            );
          case ViewState.success:
            final items = _controller.items;
            return RefreshIndicator(
              onRefresh: () => _controller.refreshList(silent: true),
              child: ListView.separated(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.md),
                itemCount: items.length + (_controller.hasMore ? 1 : 0),
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, i) {
                  if (i >= items.length) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    );
                  }
                  return _PersonTile(profile: items[i]);
                },
              ),
            );
        }
      }),
    );
  }
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({required this.profile});

  final PublicProfile profile;

  @override
  Widget build(BuildContext context) {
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
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: AppColors.textMid,
        ),
      ),
    );
  }
}
