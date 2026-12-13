import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../auth_controller.dart';
import '../username_checker.dart';
import 'auth_scaffold.dart';

/// Kayıt ekranı: ad, soyad, kullanıcı adı (canlı müsaitlik kontrolü),
/// e-posta, şifre ve zorunlu rıza onayı.
class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  late final AuthController _controller;
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _surname = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  var _obscure = true;
  var _acceptedTerms = false;
  var _marketingOptIn = false;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<AuthController>();
  }

  @override
  void dispose() {
    for (final c in [_name, _surname, _username, _email, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final outcome = await _controller.signUp(
      email: _email.text,
      password: _password.text,
      username: _username.text,
      name: _name.text,
      surname: _surname.text,
      acceptedTerms: _acceptedTerms,
      marketingOptIn: _marketingOptIn,
    );
    if (!mounted) return;
    switch (outcome) {
      case SignUpOutcome.signedIn:
        Get.offAllNamed(Routes.home);
      case SignUpOutcome.needsEmailConfirmation:
        // E-posta doğrulaması zorunluysa: bilgi ekranına geç.
        Get.offAllNamed(Routes.login);
        Get.snackbar(
          'E-postanı doğrula',
          '${_email.text} adresine gönderdiğimiz bağlantıyla hesabını '
              'doğruladıktan sonra giriş yapabilirsin.',
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 6),
        );
      case SignUpOutcome.failed:
        break; // hata mesajı alan içinde/snackbar'da gösterildi
    }
  }

  @override
  Widget build(BuildContext context) {
    final checker = _controller.usernameChecker;

    return AuthScaffold(
      title: 'Kayıt ol',
      subtitle: 'Birkaç bilgiyle hesabını oluştur, topluluğa katıl.',
      formKey: _formKey,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AuthTextField(
                controller: _name,
                label: 'Ad',
                hint: 'Adın',
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.givenName],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: AuthTextField(
                controller: _surname,
                label: 'Soyad',
                hint: 'Soyadın',
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.familyName],
              ),
            ),
          ],
        ),
        // Kullanıcı adı: yazarken canlı müsaitlik kontrolü.
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Obx(() {
            final status = checker.status.value;
            return TextFormField(
              controller: _username,
              onChanged: checker.onChanged,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Bir kullanıcı adı seç.';
                }
                if (!UsernameChecker.isValid(v)) {
                  return '3-20 karakter; harf, rakam ve alt çizgi.';
                }
                return null;
              },
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.username],
              decoration: InputDecoration(
                labelText: 'Kullanıcı adı',
                hintText: 'film_kurdu',
                prefixText: '@ ',
                suffixIcon: _statusIcon(status),
                helperText: 'Diğer kullanıcılar seni bu adla bulur.',
                helperMaxLines: 2,
              ),
            );
          }),
        ),
        AuthTextField(
          controller: _email,
          label: 'E-posta',
          hint: 'ornek@eposta.com',
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          validator: (v) =>
              (v == null || v.trim().isEmpty) ? 'E-postanı gir.' : null,
        ),
        AuthTextField(
          controller: _password,
          label: 'Şifre',
          hint: 'En az 6 karakter',
          obscure: _obscure,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.newPassword],
          suffixIcon: IconButton(
            icon: Icon(
              _obscure
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              color: AppColors.textMid,
            ),
            onPressed: () => setState(() => _obscure = !_obscure),
          ),
          validator: (v) => (v == null || v.length < 6)
              ? 'Şifre en az 6 karakter olmalı.'
              : null,
        ),
        // Rıza onayları
        CheckboxListTile(
          value: _acceptedTerms,
          onChanged: (v) => setState(() => _acceptedTerms = v ?? false),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          activeColor: AppColors.primary,
          title: Text.rich(
            TextSpan(
              text: 'Aydınlatma metnini ve kullanım koşullarını okudum, ',
              style: Theme.of(context).textTheme.bodySmall,
              children: const [
                TextSpan(
                  text: 'kabul ediyorum.',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
        CheckboxListTile(
          value: _marketingOptIn,
          onChanged: (v) => setState(() => _marketingOptIn = v ?? false),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          activeColor: AppColors.primary,
          title: Text(
            'İsteğe bağlı: yeni öneriler ve duyurular için e-posta almak '
            'istiyorum.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Obx(
          () => _controller.errorMessage.value == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Text(
                    _controller.errorMessage.value!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
        ),
        Obx(
          () => FilledButton(
            onPressed: (_controller.isBusy.value || !_acceptedTerms)
                ? null
                : _submit,
            child: _controller.isBusy.value
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Hesap oluştur'),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Zaten hesabın var mı?',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textMid),
            ),
            TextButton(
              onPressed: () => Get.offNamed(Routes.login),
              child: const Text('Giriş yap'),
            ),
          ],
        ),
      ],
    );
  }

  Widget? _statusIcon(UsernameStatus status) {
    switch (status) {
      case UsernameStatus.checking:
        return const SizedBox(
          width: 24,
          height: 24,
          child: Padding(
            padding: EdgeInsets.all(3),
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      case UsernameStatus.available:
        return const Icon(Icons.check_circle_outline, color: Colors.green);
      case UsernameStatus.taken:
        return Icon(
          Icons.error_outline,
          color: Theme.of(Get.context!).colorScheme.error,
        );
      default:
        return null;
    }
  }
}
