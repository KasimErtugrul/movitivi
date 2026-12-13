import 'dart:async';

import 'package:dio/dio.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Uygulamanın tüm katmanlarında kullanılan tek hata türü.
///
/// Repository'ler ham Postgrest / Dio / Auth hatalarını buraya çevirir,
/// controller'lar sadece [AppException] yakalar ve [message]'ı kullanıcıya gösterir.
class AppException implements Exception {
  const AppException(this.message, {this.code});

  final String message;
  final String? code;

  factory AppException.from(Object error) {
    if (error is AppException) return error;
    if (error is PostgrestException) return _fromPostgrest(error);
    if (error is AuthException) {
      return AuthFailure(_authMessage(error.message), code: error.statusCode);
    }
    if (error is DioException) return _fromDio(error);
    if (error is TimeoutException) return const NetworkException();

    final name = error.runtimeType.toString();
    if (name == 'SocketException' || name == 'ClientException') {
      return const NetworkException();
    }
    if (name == 'FunctionException') {
      return const ServerException('İşlem şu an gerçekleştirilemedi.');
    }
    return UnknownException(error.toString());
  }

  static AppException _fromPostgrest(PostgrestException e) {
    final code = e.code;
    if (code == '23505') return ConflictException(code: code);
    if (code == '23503') {
      return ValidationException(
        message: 'İlgili kayıt bulunamadı.',
        code: code,
      );
    }
    if (code == '23514') {
      return ValidationException(
        message: 'Girdiğin bilgiler kurallara uymuyor (örneğin yazı çok kısa).',
        code: code,
      );
    }
    if (code == 'P0001') {
      return ValidationException(message: e.message, code: code);
    }
    if (code == '42501' || code == 'PGRST301' || code == 'PGRST303') {
      return UnauthorizedException(code: code);
    }
    if (code == 'PGRST116') return NotFoundException(code: code);
    return ServerException(e.message, code: code);
  }

  static AppException _fromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return const NetworkException();
      case DioExceptionType.badResponse:
        final status = e.response?.statusCode;
        if (status == 401) {
          return const UnauthorizedException(
            message: 'TMDB anahtarı geçersiz.',
          );
        }
        if (status == 404) return const NotFoundException();
        if (status == 429) return const RateLimitException();
        return ServerException('Sunucu hatası ($status).', code: '$status');
      default:
        return UnknownException(e.message ?? e.toString());
    }
  }

  static String _authMessage(String m) {
    final l = m.toLowerCase();
    if (l.contains('invalid login credentials')) {
      return 'E-posta veya şifre hatalı.';
    }
    if (l.contains('email not confirmed')) {
      return 'E-posta adresin henüz doğrulanmadı.';
    }
    if (l.contains('already registered')) {
      return 'Bu e-posta ile zaten bir hesap var.';
    }
    if (l.contains('password should be')) {
      return 'Şifre çok kısa ya da zayıf.';
    }
    if (l.contains('rate limit')) {
      return 'Çok fazla deneme yaptın, biraz bekleyip tekrar dene.';
    }
    if (l.contains('database error saving new user')) {
      return 'Kullanıcı adı geçersiz ya da başkası tarafından kullanılıyor.';
    }
    return m;
  }

  @override
  String toString() => '$runtimeType($message${code != null ? ', $code' : ''})';
}

class NetworkException extends AppException {
  const NetworkException() : super('İnternet bağlantını kontrol et.');
}

class UnauthorizedException extends AppException {
  const UnauthorizedException({
    String message = 'Bu işlem için giriş yapmalısın.',
    String? code,
  }) : super(message, code: code);
}

class AuthFailure extends AppException {
  const AuthFailure(super.message, {super.code});
}

class NotFoundException extends AppException {
  const NotFoundException({String message = 'Kayıt bulunamadı.', String? code})
    : super(message, code: code);
}

class ValidationException extends AppException {
  const ValidationException({required String message, String? code})
    : super(message, code: code);
}

class ConflictException extends AppException {
  const ConflictException({
    String message = 'Bu kayıt zaten mevcut.',
    String? code,
  }) : super(message, code: code);
}

class AlreadySharedException extends AppException {
  const AlreadySharedException()
    : super('Bu içerik az önce başkası tarafından önerildi.', code: '23505');
}

class RateLimitException extends AppException {
  const RateLimitException()
    : super('Çok fazla istek gönderildi, biraz sonra tekrar dene.');
}

class ServerException extends AppException {
  const ServerException(super.message, {super.code});
}

class UnknownException extends AppException {
  const UnknownException(this.detail) : super('Beklenmeyen bir hata oluştu.');
  final String detail;
}

Future<T> guard<T>(Future<T> Function() action) async {
  try {
    return await action();
  } catch (e) {
    throw AppException.from(e);
  }
}
