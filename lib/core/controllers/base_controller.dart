import 'package:get/get.dart';

import '../errors/app_exception.dart';

/// Tüm controller'ların ortak tabanı: tek tip hata yönetimi ve "meşgul" durumu.
abstract class BaseController extends GetxController {
  /// Son hata mesajı (arayüz isterse ekranda gösterir). Başarılı işlemde temizlenir.
  final errorMessage = RxnString();

  /// Buton üzerinde spinner göstermek için ("kaydediliyor...").
  final isBusy = false.obs;

  /// false yaparsan hata sadece [errorMessage]'a yazılır, snackbar gösterilmez.
  bool get snackbarOnError => true;

  void handleError(Object error) {
    final e = AppException.from(error);
    errorMessage.value = e.message;
    if (snackbarOnError) {
      try {
        Get.snackbar('Hata', e.message, snackPosition: SnackPosition.BOTTOM);
      } catch (_) {
        // Overlay henüz hazır değilse (ör. açılışta) sessizce geç.
      }
    }
  }

  void clearError() => errorMessage.value = null;

  /// [action]'ı çalıştırır. Hata olursa bildirir ve null döner.
  Future<T?> run<T>(Future<T> Function() action, {bool busy = false}) async {
    if (busy) isBusy.value = true;
    try {
      clearError();
      return await action();
    } catch (e) {
      handleError(e);
      return null;
    } finally {
      if (busy) isBusy.value = false;
    }
  }

  /// Dönüş değeri olmayan işlemler için: başarılıysa true, hata olduysa false.
  Future<bool> attempt(
    Future<void> Function() action, {
    bool busy = false,
  }) async {
    if (busy) isBusy.value = true;
    try {
      clearError();
      await action();
      return true;
    } catch (e) {
      handleError(e);
      return false;
    } finally {
      if (busy) isBusy.value = false;
    }
  }
}
