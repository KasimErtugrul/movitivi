import 'package:get/get.dart';

import '../../core/services/auth_service.dart';
import 'splash_controller.dart';

class SplashBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(SplashController(Get.find<AuthService>()));
  }
}
