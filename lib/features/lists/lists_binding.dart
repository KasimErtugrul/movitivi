import 'package:get/get.dart';

import '../../core/controllers/session_controller.dart';
import '../../data/repositories/list_repository.dart';
import 'lists_controller.dart';

/// Rota argümanları (isteğe bağlı): {'userId': String}  — yoksa kendi listen.
class ListsBinding extends Bindings {
  @override
  void dependencies() {
    final args = Get.arguments;
    final userId = args is Map<String, dynamic>
        ? args['userId'] as String?
        : null;
    Get.lazyPut<ListsController>(
      () => ListsController(
        userId: userId,
        lists: Get.find<ListRepository>(),
        session: Get.find<SessionController>(),
      ),
      tag: ListsController.tagFor(userId),
    );
  }
}
