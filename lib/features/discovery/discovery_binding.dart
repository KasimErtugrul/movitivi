import 'package:get/get.dart';

import '../../data/repositories/discovery_repository.dart';
import 'discovery_controller.dart';

class DiscoveryBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<DiscoveryController>(
      () => DiscoveryController(Get.find<DiscoveryRepository>()),
    );
  }
}
