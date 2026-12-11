import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';

/// What the user chose on the final onboarding step.
enum OnboardingStartAction { login, register, guest, worker }

/// Final-step sheet: one primary path to sign in, plus the secondary entries
/// that used to crowd every slide.
class OnboardingStartSheet {
  const OnboardingStartSheet._();

  static Future<OnboardingStartAction?> show(BuildContext context) {
    return ServioBottomSheet.show<OnboardingStartAction>(
      context,
      title: 'Siap mulai?',
      subtitle:
          'Masuk untuk memesan layanan, atau coba jelajahi katalog sebagai tamu.',
      child: const _OnboardingStartSheetBody(),
    );
  }
}

class _OnboardingStartSheetBody extends StatelessWidget {
  const _OnboardingStartSheetBody();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ServioButton.primary(
          label: 'Masuk',
          useBrandGradient: true,
          onPressed: () =>
              Navigator.of(context).pop(OnboardingStartAction.login),
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioButton.outline(
          label: 'Daftar Pelanggan',
          onPressed: () =>
              Navigator.of(context).pop(OnboardingStartAction.register),
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioButton.secondary(
          label: 'Jelajahi Sebagai Tamu',
          onPressed: () =>
              Navigator.of(context).pop(OnboardingStartAction.guest),
        ),
        const SizedBox(height: AppSpacing.lg),
        _WorkerLink(
          onTap: () =>
              Navigator.of(context).pop(OnboardingStartAction.worker),
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}

class _WorkerLink extends StatelessWidget {
  const _WorkerLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.pillAll,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  PhosphorIconsRegular.identificationBadge,
                  size: 16,
                  color: colors.textSecondary,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  'Aktivasi Undangan Teknisi',
                  style: context.servioText.caption.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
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
