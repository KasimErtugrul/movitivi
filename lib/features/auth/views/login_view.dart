import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../auth_controller.dart';
import 'auth_scaffold.dart';

/// E-posta + şifre ile giriş. Google ile giriş ve kayıt bağlantısı içerir.
class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  late final AuthController _controller;
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  var _obscure = true;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<AuthController>();
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await _controller.signIn(_email.text, _password.text);
    if (ok) Get.offAllNamed(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Giriş yap',
      subtitle: 'Hesabınla devam et, kaldığın yerden devam et.',
      formKey: _formKey,
      children: [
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
          hint: '••••••••',
          obscure: _obscure,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.password],
          suffixIcon: IconButton(
            icon: Icon(
              _obscure
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              color: AppColors.textMid,
            ),
            onPressed: () => setState(() => _obscure = !_obscure),
          ),
          validator: (v) =>
              (v == null || v.isEmpty) ? 'Şifreni gir.' : null,
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => Get.toNamed(Routes.forgotPassword),
            child: const Text('Şifremi unuttum'),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        // Hata mesajı (snackbar dışında da alan içinde gösterilir).
        Obx(
          () => _controller.errorMessage.value == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Text(
                    _controller.errorMessage.value!,
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.error),
                    textAlign: TextAlign.center,
                  ),
                ),
        ),
        Obx(
          () => FilledButton(
            onPressed:
                _controller.isBusy.value ? null : _submit,
            child: _controller.isBusy.value
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Giriş yap'),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        OutlinedButton.icon(
          onPressed: _controller.signInWithGoogle,
          icon: const Icon(Icons.g_mobiledata, size: 30),
          label: const Text('Google ile devam et'),
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Hesabın yok mu?',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: AppColors.textMid)),
            TextButton(
              onPressed: () => Get.offNamed(Routes.register),
              child: const Text('Kayıt ol'),
            ),
          ],
        ),
      ],
    );
  }
}
