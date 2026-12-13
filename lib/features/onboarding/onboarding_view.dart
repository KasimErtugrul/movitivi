import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import 'onboarding_controller.dart';

/// Tanıtım ekranı: kaydırmalı 3 sayfa + sayfa noktaları + atla/ileri.
///
/// Responsive: telefon dikeyde tek kolon, geniş ekranlarda (tablet/masaüstü)
/// içerik ortalanır ve maksimum genişlik sınırlanır.
class OnboardingView extends StatelessWidget {
  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<OnboardingController>();
    final size = MediaQuery.sizeOf(context);
    final wide = AppBreakpoints.isExpanded(size.width);
    final contentWidth = wide ? 520.0 : size.width * 0.9;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: contentWidth,
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: c.skip,
                    child: const Text('Atla'),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: c.pageController,
                    itemCount: c.pages.length,
                    onPageChanged: c.onPageChanged,
                    itemBuilder: (context, i) {
                      final page = c.pages[i];
                      return Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: size.height * 0.18,
                              height: size.height * 0.18,
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: AppRadius.card,
                              ),
                              child: Icon(
                                page.icon,
                                size: size.height * 0.09,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            Text(
                              page.title,
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              page.description,
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyLarge
                                  ?.copyWith(
                                      color: AppColors.textMid, height: 1.5),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      // Sayfa noktaları
                      Obx(
                        () => Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(
                            c.pages.length,
                            (i) => AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              margin: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.xs),
                              width: i == c.pageIndex.value ? 24 : 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: i == c.pageIndex.value
                                    ? AppColors.primary
                                    : AppColors.outline,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Obx(
                        () => FilledButton(
                          onPressed: c.nextPage,
                          child: Text(
                            c.isLast ? 'Başla' : 'İleri',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
