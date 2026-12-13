import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'app/bootstrap.dart';
import 'core/services/auth_service.dart';

Future<void> main() async {
  await bootstrap();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Öneri',
      home: const _HomePage(),
    );
  }
}

class _HomePage extends StatelessWidget {
  const _HomePage();

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthService>();
    return Scaffold(
      body: Center(
        child: Obx(() => Text(
              auth.isLoggedIn
                  ? 'Hoş geldin, ${auth.userId}'
                  : 'Giriş yap',
            )),
      ),
    );
  }
}