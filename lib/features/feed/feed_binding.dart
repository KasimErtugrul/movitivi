import 'package:get/get.dart';

import '../../core/controllers/session_controller.dart';
import '../../data/repositories/follow_repository.dart';
import '../../data/repositories/share_repository.dart';
import 'feed_controller.dart';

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
  }
}
