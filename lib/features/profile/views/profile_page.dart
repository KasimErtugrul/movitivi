import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme.dart';
import '../profile_view.dart';

/// Rota üzerinden açılan profil sayfası: AppBar + [ProfileView].
/// Ana sekmedeki profil görünümü AppBar'sız çalışır; başkasının profilini
/// açarken geri dönüş gerektiği için bu sarmalayıcı kullanılır.
///
/// Rota argümanları: {'username': String} (ProfileBinding okur).
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final args = Get.arguments;
    final username = args is Map<String, dynamic>
        ? args['username'] as String?
        : null;

    if (username == null || username.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(),
        body: const Center(child: Text('Kullanıcı belirtilmedi.')),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text('@$username')),
      body: ProfileView(username: username),
    );
  }
}
