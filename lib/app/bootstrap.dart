import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../core/services/supabase_service.dart';
import '../core/utils/app_storage.dart';
import '../data/repositories/lookup_repository.dart';
import 'initial_binding.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseService.initialize();
  await AppStorage.init();
  InitialBinding().dependencies();

  try {
    await Get.find<LookupRepository>().load();
  } catch (_) {}
}
