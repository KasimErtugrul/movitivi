import 'package:get/get.dart';

import '../../core/controllers/session_controller.dart';
import '../../data/models/media_type.dart';
import '../../data/repositories/lookup_repository.dart';
import '../../data/repositories/share_repository.dart';
import 'share_flow_controller.dart';

/// Rota argümanları: {'type': MediaType, 'id': int, 'title': String}
class ShareFlowBinding extends Bindings {
  @override
  void dependencies() {
    final args = Get.arguments as Map<String, dynamic>;
    Get.lazyPut<ShareFlowController>(() => ShareFlowController(
          mediaType: args['type'] as MediaType,
          itemId: args['id'] as int,
          title: (args['title'] as String?) ?? '',
          lookups: Get.find<LookupRepository>(),
          shares: Get.find<ShareRepository>(),
          session: Get.find<SessionController>(),
        ));
  }
}
