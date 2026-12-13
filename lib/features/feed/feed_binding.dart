import 'package:get/get.dart';

import '../../core/controllers/session_controller.dart';
import '../../data/repositories/follow_repository.dart';
import '../../data/repositories/lookup_repository.dart';
import '../../data/repositories/share_repository.dart';
import 'feed_controller.dart';
import 'home_rows_controller.dart';

class FeedBinding extends Bindings {
  @override
  void dependencies() {
    // fenix: sayfa kapanıp açılırsa controller yeniden oluşturulur.
    Get.lazyPut<FeedController>(
      () => FeedController(
        Get.find<ShareRepository>(),
        Get.find<FollowRepository>(),
        Get.find<SessionController>(),
      ),
      fenix: true,
    );
    // Ana sayfa vitrini: Tazeler / Çok Katılınanlar / Çok Yorumlananlar /
    // Takip ettiklerin + "Modunu seç" mood sıraları.
    Get.lazyPut<HomeRowsController>(
      () => HomeRowsController(
        Get.find<ShareRepository>(),
        Get.find<FollowRepository>(),
        Get.find<LookupRepository>(),
        Get.find<SessionController>(),
      ),
      fenix: true,
    );
  }
}
