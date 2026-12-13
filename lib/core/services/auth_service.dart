import 'dart:async';

import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../errors/app_exception.dart';

class AuthService extends GetxService {
  AuthService(this._db);

  final SupabaseClient _db;

  final Rxn<User> user = Rxn<User>();
  StreamSubscription<AuthState>? _sub;

  bool get isLoggedIn => user.value != null;
  String? get userId => user.value?.id;
  String get requireUserId => userId ?? (throw const UnauthorizedException());

  @override
  void onInit() {
    super.onInit();
    user.value = _db.auth.currentUser;
    _sub = _db.auth.onAuthStateChange.listen((state) {
      user.value = state.session?.user;
    });
  }

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String username,
    String name = '',
    String surname = '',
  }) => guard(() async {
    final res = await _db.auth.signUp(
      email: email.trim(),
      password: password,
      data: {
        'username': username.trim(),
        'name': name.trim(),
        'surname': surname.trim(),
      },
    );
    return res.session == null;
  });

  Future<void> signIn({required String email, required String password}) =>
      guard(() async {
        await _db.auth.signInWithPassword(
          email: email.trim(),
          password: password,
        );
      });

  Future<void> signInWithGoogle({String? redirectTo}) => guard(() async {
    await _db.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: redirectTo,
    );
  });

  Future<void> signOut() => guard(() => _db.auth.signOut());

  Future<void> sendPasswordReset(String email, {String? redirectTo}) => guard(
    () => _db.auth.resetPasswordForEmail(email.trim(), redirectTo: redirectTo),
  );

  Future<void> updatePassword(String newPassword) => guard(() async {
    await _db.auth.updateUser(UserAttributes(password: newPassword));
  });

  /// Hesap silme sunucudaki `delete-account` Edge Function'ına bağlıdır.
  /// Fonksiyon yoksa/erişilemezse anlamlı bir Türkçe hata döner.
  Future<void> deleteAccount() => guard(() async {
    try {
      await _db.functions.invoke('delete-account');
    } catch (e) {
      if (e is AppException) rethrow;
      throw const ServerException(
        'Hesap silme servisi şu an kullanılamıyor. '
        'Lütfen daha sonra tekrar dene.',
      );
    }
    await _db.auth.signOut();
  });
}
