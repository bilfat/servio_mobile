import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/servio_button.dart';

/// 4-step progress indicator banner for [BookingWizardScreen].
class WizardStepProgressBar extends StatelessWidget {
  const WizardStepProgressBar({super.key, required this.currentStep});

  final int currentStep;

  static const List<String> _stepTitles = <String>[
    'Layanan & Keluhan',
    'Lokasi & Cakupan',
    'Jadwal Kunjungan',
    'Ringkasan & Bayar',
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text(
                  'Langkah $currentStep dari 4',
                  style: AppTypography.tabularStyle(
                    textTheme.caption.copyWith(
                      color: colors.primaryBright,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  _stepTitles[currentStep - 1],
                  style: textTheme.caption.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (var step = 1; step <= 4; step++) ...[
                Expanded(
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: step < currentStep
                          ? colors.success
                          : step == currentStep
                          ? colors.primaryBright
                          : colors.surfaceSoft,
                      borderRadius: AppRadius.pillAll,
                    ),
                  ),
                ),
                if (step < 4) const SizedBox(width: AppSpacing.xs),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Validation error banner shown above step content when advancing fails.
class WizardStepErrorBanner extends StatelessWidget {
  const WizardStepErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      key: const ValueKey('wizard_step_error_banner'),
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.errorSubtle,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.error),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(PhosphorIconsFill.warningCircle, size: 18, color: colors.error),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: textTheme.bodySecondary.copyWith(
                color: colors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sticky bottom action bar (`Sebelumnya` + `Lanjut` / `Konfirmasi & Buat Pesanan`).
class WizardBottomBar extends StatelessWidget {
  const WizardBottomBar({
    super.key,
    required this.currentStep,
    required this.onPrevious,
    required this.onNext,
    this.requiresSurveyPayment = false,
  });

  final int currentStep;
  final VoidCallback? onPrevious;
  final VoidCallback onNext;
  final bool requiresSurveyPayment;

  @override
  Widget build(BuildContext context) {
    final isFinal = currentStep == 4;
    final nextLabel = !isFinal
        ? 'Lanjut'
        : requiresSurveyPayment
        ? 'Booking & Bayar'
        : 'Konfirmasi Booking (Gratis)';
    final width = MediaQuery.sizeOf(context).width;
    final useVerticalOnFinal = isFinal && width <= 420;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: useVerticalOnFinal
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ServioButton.primary(
                  label: nextLabel,
                  icon: PhosphorIconsFill.checkCircle,
                  onPressed: onNext,
                ),
                if (onPrevious != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  ServioButton.outline(
                    label: 'Sebelumnya',
                    onPressed: onPrevious,
                  ),
                ],
              ],
            )
          : Row(
              children: [
                if (onPrevious != null) ...[
                  Expanded(
                    child: ServioButton.outline(
                      label: 'Sebelumnya',
                      onPressed: onPrevious,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                ],
                Expanded(
                  flex: isFinal ? 2 : 1,
                  child: ServioButton.primary(
                    label: nextLabel,
                    icon: isFinal
                        ? PhosphorIconsFill.checkCircle
                        : PhosphorIconsRegular.arrowRight,
                    onPressed: onNext,
                  ),
                ),
              ],
            ),
    );
  }
}
