import 'package:get/get.dart';

import '../../core/controllers/session_controller.dart';
import '../../data/repositories/comment_repository.dart';
import 'comments_controller.dart';

/// Rota argümanları: {'shareId': int}
/// Sayfada: Get.find<CommentsController>(tag: CommentsController.tagFor(shareId))
class CommentsBinding extends Bindings {
  @override
  void dependencies() {
    final args = Get.arguments as Map<String, dynamic>;
    final shareId = args['shareId'] as int;
    Get.lazyPut<CommentsController>(
      () => CommentsController(
        shareId: shareId,
        comments: Get.find<CommentRepository>(),
        session: Get.find<SessionController>(),
      ),
      tag: CommentsController.tagFor(shareId),
    );
  }
}
