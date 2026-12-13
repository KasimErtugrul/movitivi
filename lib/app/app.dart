import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_auth_ui/supabase_auth_ui.dart';

import 'routes.dart';
import 'theme.dart';

/// Uygulama kökü: tema + route tablosu. Başlangıç ekranı Splash; oturum
/// ve onboarding durumuna göre yönlendirmeyi SplashController yapar.
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Movitivi',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      initialRoute: Routes.splash,
      getPages: AppPages.pages,
      // Supabase Auth UI e-posta doğrulama linkleri için yerelleştirme.
      localizationsDelegates:
          SupabaseAuthUILocalizations.localizationsDelegates,
      supportedLocales: SupabaseAuthUILocalizations.supportedLocales,
    );
  }
}
