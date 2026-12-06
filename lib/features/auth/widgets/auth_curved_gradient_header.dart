import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';

/// Curved wave brand-gradient header for Auth screens (`LoginScreen` & `RegisterCustomerScreen`).
class AuthCurvedGradientHeader extends StatelessWidget {
  const AuthCurvedGradientHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.showBackButton,
    this.onBack,
  });

  final String title;
  final String subtitle;
  final bool? showBackButton;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final effectiveShowBack = showBackButton ?? Navigator.of(context).canPop();

    return ClipPath(
      clipper: const _AuthWaveClipper(),
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: ServioColorTokens.authHeaderGradient,
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.xxl + AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    if (effectiveShowBack)
                      Align(
                        alignment: Alignment.topLeft,
                        child: Semantics(
                          button: true,
                          label: 'Kembali',
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            child: Material(
                              color: Colors.transparent,
                              borderRadius: AppRadius.pillAll,
                              child: InkWell(
                                key: const ValueKey('auth_header_back_btn'),
                                onTap:
                                    onBack ??
                                    () => Navigator.of(context).maybePop(),
                                borderRadius: AppRadius.pillAll,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: ServioColorTokens.onPrimary
                                        .withValues(alpha: 0.16),
                                    borderRadius: AppRadius.pillAll,
                                    border: Border.all(
                                      color: ServioColorTokens.onPrimary
                                          .withValues(alpha: 0.28),
                                    ),
                                  ),
                                  child: const Center(
                                    widthFactor: 1.0,
                                    heightFactor: 1.0,
                                    child: Icon(
                                      PhosphorIconsBold.arrowLeft,
                                      size: 20,
                                      color: ServioColorTokens.onPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    Padding(
                      padding: EdgeInsets.only(
                        top: effectiveShowBack ? AppSpacing.xs : 0,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(AppSpacing.xs),
                        decoration: BoxDecoration(
                          color: ServioColorTokens.onPrimary.withValues(
                            alpha: 0.18,
                          ),
                          borderRadius: AppRadius.heroAll,
                          border: Border.all(
                            color: ServioColorTokens.onPrimary.withValues(
                              alpha: 0.32,
                            ),
                          ),
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          decoration: BoxDecoration(
                            color: ServioColorTokens.onPrimary,
                            borderRadius: AppRadius.cardAll,
                          ),
                          child: Image.asset(
                            'assets/images/logo_servio.png',
                            width: 36,
                            height: 36,
                            fit: BoxFit.contain,
                            semanticLabel: 'Logo Servio',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: context.servioText.h1.copyWith(
                    color: ServioColorTokens.onPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: context.servioText.bodySecondary.copyWith(
                    color: ServioColorTokens.onPrimary.withValues(alpha: 0.90),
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

class _AuthWaveClipper extends CustomClipper<Path> {
  const _AuthWaveClipper();

  @override
  Path getClip(Size size) {
    final path = Path()
      ..lineTo(0, size.height - 28)
      ..quadraticBezierTo(
        size.width * 0.28,
        size.height,
        size.width * 0.56,
        size.height - 18,
      )
      ..quadraticBezierTo(
        size.width * 0.82,
        size.height - 36,
        size.width,
        size.height - 12,
      )
      ..lineTo(size.width, 0)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
