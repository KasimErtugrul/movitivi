import 'package:get/get.dart';

import '../../data/repositories/share_repository.dart';
import '../../data/repositories/tmdb_repository.dart';
import 'media_search_controller.dart';

class SearchBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<MediaSearchController>(() => MediaSearchController(
          Get.find<TmdbRepository>(),
          Get.find<ShareRepository>(),
        ));
  }
}
