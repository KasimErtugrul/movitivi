import 'package:get/get.dart';

import '../../core/controllers/session_controller.dart';
import '../../core/services/auth_service.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/repositories/profile_repository.dart';
import 'edit_profile_controller.dart';
import 'privacy_settings_controller.dart';

class PrivacySettingsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<PrivacySettingsController>(
      () => PrivacySettingsController(
        Get.find<ProfileRepository>(),
        Get.find<AccountRepository>(),
        Get.find<AuthService>(),
        Get.find<SessionController>(),
      ),
    );
  }
}

class EditProfileBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<EditProfileController>(
      () => EditProfileController(
        Get.find<ProfileRepository>(),
        Get.find<SessionController>(),
      ),
    );
  }
}
