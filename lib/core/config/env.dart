import 'package:envied/envied.dart';

part 'env.g.dart';

/// Ortam değerleri: derleme zamanında .env dosyasından üretilir.
///
/// `dart run build_runner build --delete-conflicting-outputs` komutu
/// env.g.dart'ı üretir. Değerler tip güvenli sabitlerdir; .env'de eksik
/// alan varsa build başarısız olur, dolayısıyla ayrı bir
/// assertConfigured() kontrolüne gerek kalmaz.
@Envied(path: '.env')
abstract final class Env {
  @EnviedField(varName: 'SUPABASE_URL')
  static const String supabaseUrl = _Env.supabaseUrl;

  @EnviedField(varName: 'SUPABASE_ANON_KEY')
  static const String supabaseAnonKey = _Env.supabaseAnonKey;

  @EnviedField(varName: 'TMDB_TOKEN')
  static const String tmdbToken = _Env.tmdbToken;

  @EnviedField(varName: 'TMDB_LANGUAGE', defaultValue: 'tr-TR')
  static const String tmdbLanguage = _Env.tmdbLanguage;
}
