import 'package:get/get.dart';

import '../../core/controllers/session_controller.dart';
import '../../core/services/auth_service.dart';
import '../../data/repositories/profile_repository.dart';
import 'auth_controller.dart';

class AuthBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AuthController>(
      () => AuthController(
        Get.find<AuthService>(),
        Get.find<ProfileRepository>(),
        Get.find<SessionController>(),
      ),
    );
  }
}
