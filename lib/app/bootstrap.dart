import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../core/config/env.dart';
import '../core/services/supabase_service.dart';
import '../data/repositories/lookup_repository.dart';
import 'initial_binding.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  Env.assertConfigured();
  await SupabaseService.initialize();
  InitialBinding().dependencies();

  try {
    await Get.find<LookupRepository>().load();
  } catch (_) {}
}
