import 'package:get/get.dart';

import '../../data/repositories/profile_repository.dart';

enum UsernameStatus { idle, invalid, checking, available, taken }

/// Kullanıcı adı doğrulama + (gecikmeli) müsaitlik kontrolü.
/// Kayıt ve profil düzenleme controller'ları ortak kullanır.
///
/// Arayüz: `TextField(onChanged: checker.onChanged)` ve
/// `Obx(() => checker.status.value ...)`.
class UsernameChecker {
  UsernameChecker(this._profiles, {String? Function()? ownUsername})
    : _ownUsername = ownUsername {
    _worker = debounce<String>(
      _input,
      _check,
      time: const Duration(milliseconds: 500),
    );
  }

  final ProfileRepository _profiles;
  final String? Function()? _ownUsername;

  final status = UsernameStatus.idle.obs;
  final _input = ''.obs;
  late final Worker _worker;

  /// Veritabanındaki kısıtla aynı: 3-20 karakter, harf/rakam/alt çizgi.
  static final _pattern = RegExp(r'^[a-zA-Z0-9_]{3,20}$');
  static bool isValid(String v) => _pattern.hasMatch(v.trim());

  bool get isOk =>
      status.value == UsernameStatus.available ||
      status.value == UsernameStatus.idle;

  void onChanged(String raw) {
    final value = raw.trim();
    if (value.isEmpty) {
      _input.value = '';
      status.value = UsernameStatus.idle;
      return;
    }
    if (!isValid(value)) {
      status.value = UsernameStatus.invalid;
      return;
    }
    if (value == _ownUsername?.call()) {
      _input.value = value;
      status.value = UsernameStatus.idle;
      return;
    }
    if (value == _input.value &&
        (status.value == UsernameStatus.available ||
            status.value == UsernameStatus.taken ||
            status.value == UsernameStatus.checking)) {
      return;
    }
    status.value = UsernameStatus.checking;
    _input.value = value;
  }

  Future<void> _check(String value) async {
    if (value.isEmpty || !isValid(value) || value == _ownUsername?.call()) {
      return;
    }
    try {
      final free = await _profiles.isUsernameAvailable(value);
      if (_input.value != value) return; // kullanıcı yazmaya devam etmiş
      status.value = free ? UsernameStatus.available : UsernameStatus.taken;
    } catch (_) {
      if (_input.value == value) status.value = UsernameStatus.idle;
    }
  }

  void dispose() => _worker.dispose();
}
