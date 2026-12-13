import 'package:flutter/material.dart';

/// Movitivi teması: film odaklı koyu tema (Material 3).
///
/// Renkler ve boşluklar uygulama genelinde tutarlılık için buradan alınır:
/// `Theme.of(context).colorScheme` / `AppSpacing` / `AppRadius`.
abstract final class AppColors {
  static const background = Color(0xFF0B0E14);
  static const surface = Color(0xFF141922);
  static const surfaceHigh = Color(0xFF1C2330);
  static const outline = Color(0xFF2A3342);
  static const primary = Color(0xFFE5432D); // sinema kırmızısı
  static const primarySoft = Color(0x33E5432D);
  static const onPrimary = Colors.white;
  static const textHigh = Color(0xFFF2F4F8);
  static const textMid = Color(0xFF9AA4B5);
}

/// Ekran genişliğine göre kırılım noktaları (responsive kararlar için).
abstract final class AppBreakpoints {
  static const compact = 600;
  static const medium = 840;
  static const expanded = 1200;

  static bool isCompact(double width) => width < compact;
  static bool isMedium(double width) => width >= compact && width < expanded;
  static bool isExpanded(double width) => width >= expanded;
}

/// Tutarlı boşluk ve yuvarlama değerleri.
abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
}

abstract final class AppRadius {
  static final field = BorderRadius.circular(14);
  static final card = BorderRadius.circular(20);
}

ThemeData buildAppTheme() {
  const scheme = ColorScheme.dark(
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    secondary: Color(0xFF4C8DFF),
    onSecondary: Colors.white,
    surface: AppColors.surface,
    onSurface: AppColors.textHigh,
    error: Color(0xFFFF6B5E),
    onError: Colors.white,
    outline: AppColors.outline,
    outlineVariant: AppColors.outline,
  );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    splashFactory: InkRipple.splashFactory,
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.textHigh,
      displayColor: AppColors.textHigh,
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.primary,
      selectionColor: AppColors.primarySoft,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      hintStyle: const TextStyle(color: AppColors.textMid),
      labelStyle: const TextStyle(color: AppColors.textMid),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: AppRadius.field,
        borderSide: const BorderSide(color: AppColors.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppRadius.field,
        borderSide: const BorderSide(color: AppColors.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppRadius.field,
        borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: AppRadius.field,
        borderSide: BorderSide(color: scheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: AppRadius.field,
        borderSide: BorderSide(color: scheme.error, width: 1.6),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        // DİKKAT: Size.fromHeight => genişlik = sonsuz. Sınırlı genişlikteki
        // bağlamlarda (Column vb.) buton tam genişliğe yayılır; ama Row/Wrap/
        // Center gibi sonsuz genişlik veren bağlamlarda layout çöker
        // ("BoxConstraints forces an infinite width"). Butonu böyle bir
        // bağlama koyacaksanız Flexible/SizedBox ile sınırlayın.
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.field),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textHigh,
        // Yukarıdaki infinite-width uyarısı burada da geçerli.
        minimumSize: const Size.fromHeight(52),
        side: const BorderSide(color: AppColors.outline),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.field),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: AppColors.surfaceHigh,
      contentTextStyle: TextStyle(color: AppColors.textHigh),
      behavior: SnackBarBehavior.floating,
    ),
    dividerTheme: const DividerThemeData(color: AppColors.outline),
  );
}
