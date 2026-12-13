class Env {
  const Env._();

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const tmdbToken = String.fromEnvironment('TMDB_TOKEN');
  static const tmdbLanguage =
      String.fromEnvironment('TMDB_LANGUAGE', defaultValue: 'tr-TR');

  static void assertConfigured() {
    final missing = <String>[
      if (supabaseUrl.isEmpty) 'SUPABASE_URL',
      if (supabaseAnonKey.isEmpty) 'SUPABASE_ANON_KEY',
      if (tmdbToken.isEmpty) 'TMDB_TOKEN',
    ];
    if (missing.isNotEmpty) {
      throw StateError(
          'Eksik --dart-define değerleri: ${missing.join(', ')}');
    }
  }
}