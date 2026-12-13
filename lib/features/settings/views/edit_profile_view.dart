import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme.dart';
import '../../../core/controllers/session_controller.dart';
import '../../../core/widgets/app_image.dart';
import '../../../data/models/profiles.dart';
import '../edit_profile_controller.dart';
import '../../auth/username_checker.dart';

/// Profil düzenleme: kullanıcı adı, ad, soyad ve avatar adresi.
///
/// Not: Storage bucket şemada bulunmadığından avatar yalnızca harici bir
/// görsel adresi (URL) olarak girilir; yükleme akışı yoktur.
class EditProfileView extends StatefulWidget {
  const EditProfileView({super.key});

  @override
  State<EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<EditProfileView> {
  late final EditProfileController _controller;
  late final TextEditingController _username;
  late final TextEditingController _name;
  late final TextEditingController _surname;
  late final TextEditingController _avatarUrl;
  final _formKey = GlobalKey<FormState>();
  Worker? _profileWorker;
  Worker? _statusWorker;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<EditProfileController>();
    _username = TextEditingController();
    _name = TextEditingController();
    _surname = TextEditingController();
    _avatarUrl = TextEditingController();
    _fillForm(_controller.current.value);
    // Profil geç yüklendiyse formu bir kez doldur.
    _profileWorker = ever<MyProfile?>(_controller.current, (p) {
      if (p != null && !_initialized) _fillForm(p);
    });
    // Kullanıcı adı durumu (gecikmeli kontrol) değiştiğinde alanı yeniden
    // doğrula; hata mesajı "taken" sonucu geldikten sonra da görünsün.
    _statusWorker = ever<UsernameStatus>(
      _controller.usernameChecker.status,
      (_) {
        if (mounted && _initialized) _formKey.currentState?.validate();
      },
    );
  }

  void _fillForm(MyProfile? p) {
    if (p == null || _initialized) return;
    setState(() {
      _username.text = p.username;
      _name.text = p.name;
      _surname.text = p.surname;
      _avatarUrl.text = p.avatarUrl ?? '';
      _initialized = true;
    });
    _controller.usernameChecker.onChanged(p.username);
  }

  @override
  void dispose() {
    _profileWorker?.dispose();
    _statusWorker?.dispose();
    _username.dispose();
    _name.dispose();
    _surname.dispose();
    _avatarUrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = Get.find<SessionController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Profili Düzenle')),
      body: Obx(() {
        final p = _controller.current.value;
        if (p == null && session.isSessionLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _AvatarPreview(url: _avatarUrl.text),
                  const SizedBox(height: AppSpacing.lg),
                  // Not: Burada Obx kullanılmaz; observable yalnızca
                  // validator içinde okunduğu için GetX reaktif kapsamı
                  // dışında kalır ve "improper use of GetX" hatası verir.
                  // Yeniden doğrulama initState'teki `ever` worker ile yapılır.
                  TextFormField(
                    controller: _username,
                    onChanged: _controller.usernameChecker.onChanged,
                    maxLength: 20,
                    textInputAction: TextInputAction.next,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    decoration: InputDecoration(
                      labelText: 'Kullanıcı adı',
                      counterText: '',
                      prefixText: '@ ',
                      prefixStyle: const TextStyle(color: AppColors.textMid),
                      suffixIcon: _usernameSuffix(),
                    ),
                    validator: (_) {
                      final s = _controller.usernameChecker.status.value;
                      if (s == UsernameStatus.taken) {
                        return 'Bu kullanıcı adı alınmış.';
                      }
                      if (s == UsernameStatus.invalid) {
                        return '3-20 karakter; harf, rakam ve alt çizgi.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _name,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Ad (yalnızca sen görebilirsin)',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _surname,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Soyad (yalnızca sen görebilirsin)',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _avatarUrl,
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Avatar adresi (URL)',
                      hintText: 'https://...',
                      helperText:
                          'Herhangi bir yerde barındırılan görselin adresi.',
                      helperMaxLines: 2,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Obx(
                    () => _controller.isBusy.value
                        ? const Center(child: CircularProgressIndicator())
                        : FilledButton(
                            onPressed: _save,
                            child: const Text('Kaydet'),
                          ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _usernameSuffix() {
    return Obx(() {
      switch (_controller.usernameChecker.status.value) {
        case UsernameStatus.checking:
          return const SizedBox(
            width: 18,
            height: 18,
            child: Padding(
              padding: EdgeInsets.all(2),
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        case UsernameStatus.available:
          return const Icon(
            Icons.check_circle_outline_rounded,
            color: Colors.green,
            size: 20,
          );
        case UsernameStatus.taken:
          return const Icon(
            Icons.error_outline_rounded,
            color: Colors.redAccent,
            size: 20,
          );
        default:
          return const SizedBox.shrink();
      }
    });
  }

  Future<void> _save() async {
    final status = _controller.usernameChecker.status.value;
    if (_formKey.currentState?.validate() != true) return;
    if (status == UsernameStatus.checking || status == UsernameStatus.taken) {
      Get.snackbar(
        'Kullanıcı adı',
        'Müsaitlik kontrolü tamamlanmadan kaydedemezsin.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }
    final ok = await _controller.save(
      username: _username.text.trim(),
      name: _name.text,
      surname: _surname.text,
      avatarUrl: _avatarUrl.text.trim().isEmpty ? null : _avatarUrl.text.trim(),
    );
    if (ok) Get.back();
  }
}

class _AvatarPreview extends StatelessWidget {
  const _AvatarPreview({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final valid = Uri.tryParse(url);
    final isHttp =
        valid != null && (valid.scheme == 'http' || valid.scheme == 'https');

    return Center(
      child: CircleAvatar(
        radius: 40,
        backgroundColor: AppColors.surfaceHigh,
        backgroundImage: isHttp ? avatarProvider(url) : null,
        child: !isHttp
            ? const Icon(
                Icons.person_rounded,
                size: 40,
                color: AppColors.textMid,
              )
            : null,
      ),
    );
  }
}
