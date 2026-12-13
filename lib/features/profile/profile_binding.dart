import 'package:get/get.dart';

import '../../core/controllers/session_controller.dart';
import '../../data/repositories/follow_repository.dart';
import '../../data/repositories/profile_repository.dart';
import '../../data/repositories/share_repository.dart';
import 'profile_controller.dart';

/// Rota argümanları: {'username': String}
/// Sayfada: Get.find<ProfileController>(tag: ProfileController.tagFor(username))
class ProfileBinding extends Bindings {
  @override
  void dependencies() {
    final username =
        (Get.arguments as Map<String, dynamic>)['username'] as String;
    Get.lazyPut<ProfileController>(
      () => ProfileController(
        username: username,
        profiles: Get.find<ProfileRepository>(),
        shares: Get.find<ShareRepository>(),
        session: Get.find<SessionController>(),
      ),
      tag: ProfileController.tagFor(username),
    );
  }
}

/// Rota argümanları: {'userId': String, 'mode': FollowListMode}
class FollowListBinding extends Bindings {
  @override
  void dependencies() {
    final args = Get.arguments as Map<String, dynamic>;
    final userId = args['userId'] as String;
    final mode = args['mode'] as FollowListMode;
    Get.lazyPut<FollowListController>(
      () => FollowListController(
        userId: userId,
        mode: mode,
        follows: Get.find<FollowRepository>(),
      ),
      tag: FollowListController.tagFor(userId, mode),
    );
  }
}
