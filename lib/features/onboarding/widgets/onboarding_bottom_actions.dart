import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/servio_button.dart';

/// Persistent bottom thumb-zone actions and slide indicators for [OnboardingScreen].
class OnboardingBottomActions extends StatelessWidget {
  const OnboardingBottomActions({
    super.key,
    required this.slideCount,
    required this.currentIndex,
    required this.onSelectSlide,
    required this.onNextSlide,
    required this.onLogin,
    required this.onRegister,
    required this.onExploreGuest,
    required this.onWorkerInvitation,
  });

  final int slideCount;
  final int currentIndex;
  final ValueChanged<int> onSelectSlide;
  final VoidCallback onNextSlide;
  final VoidCallback onLogin;
  final VoidCallback onRegister;
  final VoidCallback onExploreGuest;
  final VoidCallback onWorkerInvitation;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;
    final dotDuration = AppMotion.resolveDuration(context, AppMotion.fast);
    final isLastSlide = currentIndex >= slideCount - 1;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: AppRadius.sheetTop,
        border: Border(top: BorderSide(color: colors.border)),
        boxShadow: AppShadows.sm(isDark),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (int i = 0; i < slideCount; i++)
                      Semantics(
                        button: true,
                        selected: i == currentIndex,
                        label: 'Slide ${i + 1}',
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          child: InkWell(
                            onTap: () => onSelectSlide(i),
                            borderRadius: AppRadius.pillAll,
                            child: Center(
                              widthFactor: 1.0,
                              heightFactor: 1.0,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.xs,
                                  vertical: AppSpacing.sm,
                                ),
                                child: AnimatedContainer(
                                  duration: dotDuration,
                                  curve: AppMotion.easeFast,
                                  width: i == currentIndex ? 22 : 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: i == currentIndex
                                        ? (isDark
                                              ? colors.primaryBright
                                              : colors.primary)
                                        : colors.border,
                                    borderRadius: AppRadius.pillAll,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                if (!isLastSlide)
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    child: InkWell(
                      onTap: onNextSlide,
                      borderRadius: AppRadius.pillAll,
                      child: Center(
                        widthFactor: 1.0,
                        heightFactor: 1.0,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Lanjut',
                                style: context.servioText.caption.copyWith(
                                  color: isDark
                                      ? colors.primaryBright
                                      : colors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Icon(
                                PhosphorIconsBold.arrowRight,
                                size: 14,
                                color: isDark
                                    ? colors.primaryBright
                                    : colors.primary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                flex: 4,
                child: ServioButton.primary(
                  label: 'Masuk',
                  useBrandGradient: true,
                  onPressed: onLogin,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 6,
                child: ServioButton.outline(
                  label: 'Daftar Pelanggan',
                  onPressed: onRegister,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.md,
            children: [
              _CompactActionLink(
                label: 'Jelajahi Sebagai Tamu',
                color: colors.textSecondary,
                onTap: onExploreGuest,
              ),
              _CompactActionLink(
                label: 'Aktivasi Undangan Teknisi',
                color: isDark ? colors.primaryBright : colors.primary,
                onTap: onWorkerInvitation,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompactActionLink extends StatelessWidget {
  const _CompactActionLink({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.pillAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.md,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: context.servioText.caption.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
