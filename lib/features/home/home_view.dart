import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../core/controllers/session_controller.dart';
import '../auth/auth_controller.dart';
import '../consent/consent_gate.dart';
import '../discovery/discovery_view.dart';
import '../feed/feed_view.dart';
import '../lists/lists_view.dart';
import '../profile/profile_view.dart';

/// Ana ekran kabuğu: Feed / Keşif / Listeler / Profil sekmeleri.
///
/// Responsive: dar ekranda NavigationBar, tablet+ (≥840px) NavigationRail
/// (≥1200px'de etiketler genişler). IndexedStack sekme durumlarını korur.
class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  late final SessionController _session;
  final _index = 0.obs;

  static const _destinations = [
    _Dest(
      icon: Icons.dynamic_feed_outlined,
      selectedIcon: Icons.dynamic_feed,
      label: 'Akış',
    ),
    _Dest(
      icon: Icons.explore_outlined,
      selectedIcon: Icons.explore,
      label: 'Keşif',
    ),
    _Dest(
      icon: Icons.bookmark_outline,
      selectedIcon: Icons.bookmark,
      label: 'Listeler',
    ),
    _Dest(
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
      label: 'Profil',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _session = Get.find<SessionController>();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= 840;

    final stack = Obx(
      () => IndexedStack(
        index: _index.value,
        children: [
          const FeedView(),
          const DiscoveryView(),
          const ListsView(),
          _ProfileTab(session: _session),
        ],
      ),
    );

    // Zorunlu rızalar güncel değilse ana ekranın üzerine kapatılamaz
    // onay kapısı yerleşir (KVKK).
    final body = Obx(() {
      final consentPending =
          _session.loggedIn.value && _session.consentRequired.value;
      if (!consentPending) return stack;
      return Stack(
        children: [
          stack,
          ConsentGateView(session: _session),
        ],
      );
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      body: wide
          ? Row(
              children: [
                Obx(
                  () => NavigationRail(
                    selectedIndex: _index.value,
                    onDestinationSelected: (i) => _index.value = i,
                    extended: size.width >= 1200,
                    minExtendedWidth: 180,
                    backgroundColor: AppColors.surface,
                    indicatorColor: AppColors.primarySoft,
                    selectedLabelTextStyle: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                    unselectedLabelTextStyle: const TextStyle(
                      color: AppColors.textMid,
                    ),
                    leading: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: _AppIcon(expanded: size.width >= 1200),
                    ),
                    destinations: [
                      for (final d in _destinations)
                        NavigationRailDestination(
                          icon: Icon(d.icon),
                          selectedIcon: Icon(d.selectedIcon),
                          label: Text(d.label),
                        ),
                    ],
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ],
            )
          : Column(
              children: [
                Expanded(child: body),
                Obx(
                  () => NavigationBar(
                    selectedIndex: _index.value,
                    onDestinationSelected: (i) => _index.value = i,
                    backgroundColor: AppColors.surface,
                    indicatorColor: AppColors.primarySoft,
                    destinations: [
                      for (final d in _destinations)
                        NavigationDestination(
                          icon: Icon(d.icon),
                          selectedIcon: Icon(d.selectedIcon),
                          label: d.label,
                        ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _Dest {
  const _Dest({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

class _AppIcon extends StatelessWidget {
  const _AppIcon({required this.expanded});

  final bool expanded;

  @override
  Widget build(BuildContext context) {
    if (expanded) {
      return const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.local_movies_rounded, color: AppColors.primary),
          SizedBox(width: 8),
          Text(
            'Movitivi',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: AppColors.textHigh,
            ),
          ),
        ],
      );
    }
    return const Icon(Icons.local_movies_rounded, color: AppColors.primary);
  }
}

/// Profil sekmesi: oturum profili yüklendiğinde kendi profilini gösterir.
/// Çıkış yapınca SessionController.profile null olur; sekme boş duruma düşer.
class _ProfileTab extends StatelessWidget {
  const _ProfileTab({required this.session});

  final SessionController session;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Profilim'),
        actions: [
          IconButton(
            tooltip: 'Çıkış yap',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              final auth = Get.find<AuthController>();
              final ok = await auth.signOut();
              if (ok) Get.offAllNamed(Routes.login);
            },
          ),
        ],
      ),
      body: Obx(() {
        final profile = session.profile.value;
        if (session.isSessionLoading.value && profile == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (profile == null) {
          return const Center(child: Text('Profil yüklenemedi.'));
        }
        return ProfileView(username: profile.username);
      }),
    );
  }
}
