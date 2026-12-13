import 'package:get/get.dart';

import '../auth/auth_binding.dart';

/// Ana ekran binding'i. Şimdilik yalnızca AuthController'ı kullanılabilir
/// tutar (çıkış butonu için); akış/liste controller'ları buraya eklenecek.
class HomeBinding extends Bindings {
  @override
  void dependencies() {
    AuthBinding().dependencies();
  }
}
