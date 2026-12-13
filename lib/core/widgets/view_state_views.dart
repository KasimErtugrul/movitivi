import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../controllers/view_state.dart';

/// ViewState'e göre ortak yükleme / hata / boş görünümleri.
/// Liste ekranlarının hepsi bu widget'ları kullanır; tutarlı davranış için
/// hata ekranında [onRetry] mutlaka ver (yeniden dene butonu).

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                message!,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: AppColors.textMid),
              ),
            ],
          ],
        ),
      );
}

class ErrorView extends StatelessWidget {
  const ErrorView({
    super.key,
    required this.message,
    this.onRetry,
  });

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline,
                  size: 48, color: Theme.of(context).colorScheme.error),
              const SizedBox(height: AppSpacing.md),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              if (onRetry != null) ...[
                const SizedBox(height: AppSpacing.lg),
                OutlinedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Tekrar dene'),
                ),
              ],
            ],
          ),
        ),
      );
}

class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.title,
    this.description,
    this.icon = Icons.inbox_rounded,
  });

  final String title;
  final String? description;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 56, color: AppColors.textMid),
              const SizedBox(height: AppSpacing.md),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              if (description != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  description!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: AppColors.textMid, height: 1.5),
                ),
              ],
            ],
          ),
        ),
      );
}

/// PaginatedController tabanlı ekranlarda ortak durum seçici.
/// [state] controller'daki `state`, [errorMessage] (varsa) `errorMessage`.
/// [builder] sadece ViewState.success'te çağrılır.
class StateSwitch extends StatelessWidget {
  const StateSwitch({
    super.key,
    required this.state,
    required this.builder,
    this.errorMessage,
    this.onRetry,
    this.emptyTitle = 'Burada bir şey yok',
    this.emptyDescription,
    this.emptyIcon = Icons.inbox_rounded,
    this.loadingMessage,
  });

  final Rx<ViewState> state;
  final WidgetBuilder builder;
  final RxnString? errorMessage;
  final VoidCallback? onRetry;
  final String emptyTitle;
  final String? emptyDescription;
  final IconData emptyIcon;
  final String? loadingMessage;

  @override
  Widget build(BuildContext context) => Obx(() {
        switch (state.value) {
          case ViewState.loading:
            return LoadingView(message: loadingMessage);
          case ViewState.error:
            return ErrorView(
              message: errorMessage?.value ?? 'Bir sorun oluştu.',
              onRetry: onRetry,
            );
          case ViewState.empty:
            return EmptyView(
              title: emptyTitle,
              description: emptyDescription,
              icon: emptyIcon,
            );
          case ViewState.success:
            return builder(context);
        }
      });
}
