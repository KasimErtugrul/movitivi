import 'package:get/get.dart';

import '../../data/repositories/profile_repository.dart';
import '../../data/repositories/share_repository.dart';
import '../../data/repositories/tmdb_repository.dart';
import '../../core/controllers/session_controller.dart';
import 'media_search_controller.dart';
import 'user_search_controller.dart';

class SearchBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<MediaSearchController>(
      () => MediaSearchController(
        Get.find<TmdbRepository>(),
        Get.find<ShareRepository>(),
      ),
    );

    Get.lazyPut<UserSearchController>(
      () => UserSearchController(
        Get.find<ProfileRepository>(),
        Get.find<SessionController>(),
      ),
    );
  }
}
