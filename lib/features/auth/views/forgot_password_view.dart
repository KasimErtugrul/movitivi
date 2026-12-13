import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../auth_controller.dart';
import 'auth_scaffold.dart';

/// Şifre sıfırlama bağlantısı gönderme ekranı.
class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({super.key});

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  late final AuthController _controller;
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  var _sent = false;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<AuthController>();
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await _controller.sendPasswordReset(_email.text);
    if (ok && mounted) setState(() => _sent = true);
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Şifremi sıfırla',
      subtitle: _sent
          ? 'Bağlantı gönderildi; e-postanı kontrol et.'
          : 'E-postanı gir, sıfırlama bağlantısını oraya gönderelim.',
      formKey: _formKey,
      children: [
        if (_sent) ...[
          Icon(
            Icons.mark_email_read_outlined,
            size: 72,
            color: AppColors.primary,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            '${_email.text} adresine sıfırlama bağlantısı gönderdik. '
            'E-posta gelmezse spam klasörüne bak.',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: AppColors.textMid),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        AuthTextField(
          controller: _email,
          label: 'E-posta',
          hint: 'ornek@eposta.com',
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.email],
          validator: (v) =>
              (v == null || v.trim().isEmpty) ? 'E-postanı gir.' : null,
        ),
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
            onPressed: _controller.isBusy.value ? null : _submit,
            child: _controller.isBusy.value
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_sent ? 'Tekrar gönder' : 'Bağlantı gönder'),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Center(
          child: TextButton(
            onPressed: () => Get.offNamed(Routes.login),
            child: const Text('Girişe dön'),
          ),
        ),
      ],
    );
  }
}
