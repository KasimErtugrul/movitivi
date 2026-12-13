import 'package:get/get.dart';

import '../../core/controllers/session_controller.dart';
import '../../data/models/media_summary.dart';
import '../../data/models/media_type.dart';
import '../../data/repositories/list_repository.dart';
import '../../data/repositories/share_repository.dart';
import '../../data/repositories/tmdb_repository.dart';
import 'media_detail_controller.dart';

/// Rota argümanları: {'type': MediaType, 'id': int, 'summary': MediaSummary? (isteğe bağlı)}
///
///   Get.toNamed('/media', arguments: {'type': MediaType.movie, 'id': 278});
///
/// Sayfada: `GetView<MediaDetailController>` yerine etiketli bul:
///   final c = Get.find<MediaDetailController>(tag: MediaDetailController.tagFor(type, id));
class MediaDetailBinding extends Bindings {
  @override
  void dependencies() {
    final args = Get.arguments as Map<String, dynamic>;
    final type = args['type'] as MediaType;
    final id = args['id'] as int;
    final seed = args['summary'] as MediaSummary?;

    Get.lazyPut<MediaDetailController>(
      () => MediaDetailController(
        mediaType: type,
        itemId: id,
        seed: seed,
        tmdb: Get.find<TmdbRepository>(),
        shares: Get.find<ShareRepository>(),
        lists: Get.find<ListRepository>(),
        session: Get.find<SessionController>(),
      ),
      tag: MediaDetailController.tagFor(type, id),
    );
  }
}
