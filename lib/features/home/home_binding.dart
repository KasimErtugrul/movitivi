import 'package:get/get.dart';

import '../../core/controllers/session_controller.dart';
import '../../data/repositories/discovery_repository.dart';
import '../../data/repositories/follow_repository.dart';
import '../../data/repositories/list_repository.dart';
import '../../data/repositories/lookup_repository.dart';
import '../../data/repositories/share_repository.dart';
import '../auth/auth_binding.dart';
import '../discovery/discovery_controller.dart';
import '../feed/feed_controller.dart';
import '../feed/home_rows_controller.dart';
import '../lists/lists_controller.dart';

/// Ana ekran binding'i: dört sekmenin controller'larını kaydeder.
/// IndexedStack tüm sekmeleri ilk karede kurduğu için hepsi burada hazır
/// olmalı (fenix: çıkış-giriş sonrası yeniden yaratılır).
/// Profil sekmesi [SessionController.profile] hazır olunca kendi
/// ProfileController'ını etiketle yaratır.
class HomeBinding extends Bindings {
  @override
  void dependencies() {
    AuthBinding().dependencies(); // çıkış butonu için

    Get.lazyPut<FeedController>(
      () => FeedController(
        Get.find<ShareRepository>(),
        Get.find<FollowRepository>(),
        Get.find<SessionController>(),
      ),
      fenix: true,
    );

    // Vitrin sıraları (Tazeler / Çok Katılınanlar / Çok Yorumlananlar /
    // Takip ettiklerin + "Modunu seç"). FeedView initState'te find eder;
    // kayıt burada yoksa IndexedStack ilk karede "not found" fırlatır.
    Get.lazyPut<HomeRowsController>(
      () => HomeRowsController(
        Get.find<ShareRepository>(),
        Get.find<FollowRepository>(),
        Get.find<LookupRepository>(),
        Get.find<SessionController>(),
      ),
      fenix: true,
    );

    Get.lazyPut<DiscoveryController>(
      () => DiscoveryController(Get.find<DiscoveryRepository>()),
      fenix: true,
    );

    Get.lazyPut<ListsController>(
      () => ListsController(
        userId: null, // kendi listem
        lists: Get.find<ListRepository>(),
        session: Get.find<SessionController>(),
      ),
      tag: ListsController.tagFor(null),
      fenix: true,
    );
  }
}
