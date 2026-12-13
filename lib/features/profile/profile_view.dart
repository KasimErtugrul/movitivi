import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../core/controllers/session_controller.dart';
import '../../core/controllers/view_state.dart';
import '../../core/widgets/view_state_views.dart';
import '../../data/models/feed_item.dart';
import '../../data/repositories/profile_repository.dart';
import '../../data/repositories/share_repository.dart';
import '../feed/widgets/feed_card.dart';
import 'profile_controller.dart';

/// Herkese açık profil: bilgiler, istatistikler ve o kişinin önerileri.
/// [username] ile etiketli [ProfileController] bulunur/yaratılır; kendi
/// profilin için de aynı ekran kullanılır (isMe durumuna göre butonlar).
class ProfileView extends StatefulWidget {
  const ProfileView({super.key, required this.username});

  final String username;

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  static const _tagPrefix = 'pv_';
  late String _tag;
  final _scroll = ScrollController();
  ProfileController? _controller;

  @override
  void initState() {
    super.initState();
    _tag = '$_tagPrefix${widget.username}';
    _ensureController();
    _scroll.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant ProfileView old) {
    super.didUpdateWidget(old);
    if (old.username != widget.username) {
      _tag = '$_tagPrefix${widget.username}';
      _ensureController();
    }
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 400) {
      _controller?.loadMore();
    }
  }

  void _ensureController() {
    _controller = Get.isRegistered<ProfileController>(tag: _tag)
        ? Get.find<ProfileController>(tag: _tag)
        : Get.put(
            ProfileController(
              username: widget.username,
              profiles: Get.find<ProfileRepository>(),
              shares: Get.find<ShareRepository>(),
              session: Get.find<SessionController>(),
            ),
            tag: _tag,
          );
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    if (c == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: c.refreshAll,
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: _Header(controller: c)),
          _buildList(c),
        ],
      ),
    );
  }

  Widget _buildList(ProfileController c) {
    return Obx(() {
      final state = c.state.value;
      switch (state) {
        case ViewState.loading:
          return const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: CircularProgressIndicator()),
          );
        case ViewState.error:
          return SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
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
                    c.errorMessage.value ?? 'Bir sorun oluştu.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  OutlinedButton.icon(
                    onPressed: c.refreshAll,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Tekrar dene'),
                  ),
                ],
              ),
            ),
          );
        case ViewState.empty:
          return SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyView(
              title: 'Henüz öneri yok',
              description: c.isMe
                  ? 'İlk önerini paylaş: keşif sekmesinden bir içerik seç.'
                  : '${c.profile.value?.displayName ?? '@${c.username}'} '
                        'henüz bir şey paylaşmamış.',
              icon: Icons.movie_filter_outlined,
            ),
          );
        case ViewState.success:
          final count = c.items.length;
          return SliverPadding(
            padding: const EdgeInsets.only(bottom: AppSpacing.lg),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((context, i) {
                if (i >= count) {
                  return Obx(
                    () => c.isLoadingMore.value
                        ? const Padding(
                            padding: EdgeInsets.all(16),
                            child: Center(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : const SizedBox.shrink(),
                  );
                }
                final item = c.items[i];
                return FeedCard(
                  item: item,
                  isMine: c.isMe,
                  onToggleAgreement: () => _toggleAgreement(c, item),
                  onOpenComments: () => Get.toNamed(
                    Routes.comments,
                    arguments: {'shareId': item.shareId},
                  ),
                  onOpenProfile: c.isMe
                      ? null
                      : () => Get.toNamed(
                          Routes.profile,
                          arguments: {'username': item.username},
                        ),
                );
              }, childCount: count + 1),
            ),
          );
      }
    });
  }

  /// Katılma butonu: profildeki listede iyimser güncelleme + RPC.
  Future<void> _toggleAgreement(ProfileController c, FeedItem item) async {
    final session = Get.find<SessionController>();
    if (!await session.ensureLoggedIn()) return;

    final shares = Get.find<ShareRepository>();
    final i = c.items.indexWhere((e) => e.shareId == item.shareId);
    if (i < 0) return;

    final before = c.items[i];
    final agreeing = !before.agreedByMe;
    c.items[i] = before.copyWith(
      agreedByMe: agreeing,
      agreementCount: before.agreementCount + (agreeing ? 1 : -1),
    );
    try {
      if (agreeing) {
        await shares.agree(item.shareId);
      } else {
        await shares.unagree(item.shareId);
      }
    } catch (e) {
      if (i < c.items.length && c.items[i].shareId == before.shareId) {
        c.items[i] = before;
      }
      final session2 = Get.find<SessionController>();
      session2.handleError(e);
    }
  }
}

/// Profil üst bilgisi: avatar, ad, @kullanıcı adı, istatistikler ve takip butonu.
class _Header extends StatelessWidget {
  const _Header({required this.controller});

  final ProfileController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Obx(() {
        final profile = controller.profile.value;
        final state = controller.headerState.value;
        if (state == ViewState.loading || profile == null) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: CircularProgressIndicator(),
            ),
          );
        }
        if (state == ViewState.error) {
          return Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              controller.errorMessage.value ?? 'Kullanıcı bulunamadı.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          );
        }

        final stats = controller.stats.value;
        return Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: AppColors.surfaceHigh,
                  backgroundImage: profile.avatarUrl != null
                      ? NetworkImage(profile.avatarUrl!)
                      : null,
                  child: profile.avatarUrl == null
                      ? const Icon(
                          Icons.person_rounded,
                          size: 32,
                          color: AppColors.textMid,
                        )
                      : null,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.displayName,
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        '@${profile.username}',
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: AppColors.textMid),
                      ),
                    ],
                  ),
                ),
                _actionButton(),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                _Stat(value: stats.shares, label: 'öneri'),
                const SizedBox(width: AppSpacing.lg),
                _Stat(
                  value: stats.followers,
                  label: 'takipçi',
                  onTap: () => Get.toNamed(
                    Routes.followList,
                    arguments: {
                      'userId': profile.id,
                      'mode': FollowListMode.followers,
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                _Stat(
                  value: stats.following,
                  label: 'takip',
                  onTap: () => Get.toNamed(
                    Routes.followList,
                    arguments: {
                      'userId': profile.id,
                      'mode': FollowListMode.following,
                    },
                  ),
                ),
              ],
            ),
            // Başkasının profiliyse listelerine ve paylaşımlarına gitmek için kısayol.
            if (!controller.isMe) ...[
              const SizedBox(height: AppSpacing.md),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    side: const BorderSide(color: AppColors.outline),
                  ),
                  onPressed: () => Get.toNamed(
                    Routes.userLists,
                    arguments: {'userId': profile.id},
                  ),
                  icon: const Icon(Icons.bookmark_outline, size: 18),
                  label: const Text('Listelerini gör'),
                ),
              ),
            ],
          ],
        );
      }),
    );
  }

  Widget _actionButton() {
    final c = controller;
    return Obx(() {
      if (c.isMe) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Profili düzenle',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Get.toNamed(Routes.editProfile),
            ),
            IconButton(
              tooltip: 'Gizlilik ve hesap ayarları',
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => Get.toNamed(Routes.privacySettings),
            ),
          ],
        );
      }
      final following = c.isFollowing;
      return OutlinedButton(
        onPressed: c.toggleFollow,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 40),
          backgroundColor: following ? AppColors.surface : AppColors.primary,
          foregroundColor: following ? AppColors.textHigh : Colors.white,
          side: const BorderSide(color: AppColors.outline),
        ),
        child: Text(following ? 'Takiptesin' : 'Takip et'),
      );
    });
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, this.onTap});

  final int value;
  final String label;

  /// Takipçi/takip sayaçlarında profilin ilgili listesine gider.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$value',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.textMid),
        ),
      ],
    );
    if (onTap == null) return text;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: text,
      ),
    );
  }
}
