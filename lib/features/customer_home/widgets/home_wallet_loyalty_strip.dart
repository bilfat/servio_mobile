import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../features/auth/models/app_user.dart';

/// Authenticated Customer S-Pay Refund wallet & Loyalty hero card (`CUST-01`).
class HomeWalletLoyaltyStrip extends StatefulWidget {
  const HomeWalletLoyaltyStrip({
    super.key,
    required this.user,
    this.spayBalance = 125000,
    this.loyaltyPoints = 4250,
    required this.onSpayTap,
    required this.onLoyaltyTap,
    this.onWarrantiesTap,
  });

  final AppUser? user;
  final int spayBalance;
  final int loyaltyPoints;
  final VoidCallback onSpayTap;
  final VoidCallback onLoyaltyTap;
  final VoidCallback? onWarrantiesTap;

  @override
  State<HomeWalletLoyaltyStrip> createState() => _HomeWalletLoyaltyStripState();
}

class _HomeWalletLoyaltyStripState extends State<HomeWalletLoyaltyStrip> {
  static const List<String> _escrowSteps = <String>[
    '1. Titip Dana',
    '2. SOP Kerja',
    '3. Rilis/Refund',
  ];

  bool _isBalanceHidden = false;

  String _formatPoints(int points) {
    final formatted = CurrencyFormatter.formatIdr(points).replaceFirst('Rp ', '');
    return '$formatted Poin';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final textTheme = context.servioText;
    final tierLabel = widget.user?.loyaltyTier ?? 'Gold';
    final balanceText = _isBalanceHidden
        ? 'Rp ••••••'
        : CurrencyFormatter.formatIdr(widget.spayBalance);

    return Container(
      decoration: BoxDecoration(
        gradient: ServioColorTokens.spayGradient,
        borderRadius: AppRadius.heroAll,
        boxShadow: AppShadows.md(isDark),
      ),
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      decoration: BoxDecoration(
                        color: ServioColorTokens.onPrimary.withValues(
                          alpha: 0.18,
                        ),
                        borderRadius: AppRadius.inputAll,
                        border: Border.all(
                          color: ServioColorTokens.onPrimary.withValues(
                            alpha: 0.26,
                          ),
                        ),
                      ),
                      child: Image.asset(
                        'assets/images/logo_spay.png',
                        fit: BoxFit.contain,
                        semanticLabel: 'Logo S-Pay',
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        'S-Pay Refund',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.h3.copyWith(
                          color: ServioColorTokens.onPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: ServioColorTokens.onPrimary.withValues(alpha: 0.16),
                    borderRadius: AppRadius.pillAll,
                    border: Border.all(
                      color: ServioColorTokens.onPrimary.withValues(
                        alpha: 0.26,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        PhosphorIconsFill.shieldCheck,
                        size: 13,
                        color: ServioColorTokens.onPrimary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          'Escrow Terproteksi',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.microLabel.copyWith(
                            color: ServioColorTokens.onPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: ServioColorTokens.onPrimary.withValues(alpha: 0.14),
              borderRadius: AppRadius.cardAll,
              border: Border.all(
                color: ServioColorTokens.onPrimary.withValues(alpha: 0.24),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: widget.onSpayTap,
                          borderRadius: AppRadius.inputAll,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  balanceText,
                                  maxLines: 1,
                                  style: AppTypography.tabularStyle(
                                    textTheme.h1.copyWith(
                                      color: ServioColorTokens.onPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('spay_eye_toggle'),
                      onPressed: () {
                        setState(() => _isBalanceHidden = !_isBalanceHidden);
                      },
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      tooltip: _isBalanceHidden
                          ? 'Tampilkan saldo S-Pay'
                          : 'Sembunyikan saldo S-Pay',
                      icon: Icon(
                        _isBalanceHidden
                            ? PhosphorIconsRegular.eyeSlash
                            : PhosphorIconsRegular.eye,
                        size: 20,
                        color: ServioColorTokens.onPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: _escrowSteps
                      .map(
                        (step) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: ServioColorTokens.onPrimary.withValues(
                              alpha: 0.14,
                            ),
                            borderRadius: AppRadius.pillAll,
                            border: Border.all(
                              color: ServioColorTokens.onPrimary.withValues(
                                alpha: 0.22,
                              ),
                            ),
                          ),
                          child: Text(
                            step,
                            style: textTheme.microLabel.copyWith(
                              color: ServioColorTokens.onPrimary,
                            ),
                          ),
                        ),
                      )
                      .toList(growable: false),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: widget.onLoyaltyTap,
                    borderRadius: AppRadius.pillAll,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        widthFactor: 1.0,
                        heightFactor: 1.0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs + 2,
                          ),
                          decoration: BoxDecoration(
                            color: ServioColorTokens.onPrimary.withValues(
                              alpha: 0.18,
                            ),
                            borderRadius: AppRadius.pillAll,
                            border: Border.all(
                              color: ServioColorTokens.onPrimary.withValues(
                                alpha: 0.28,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                PhosphorIconsFill.crown,
                                size: 14,
                                color: ServioColorTokens.onPrimary,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Flexible(
                                child: Text(
                                  '${_formatPoints(widget.loyaltyPoints)} · $tierLabel',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.caption.copyWith(
                                    color: ServioColorTokens.onPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    _SpayActionChip(
                      label: 'Mutasi S-Pay',
                      icon: PhosphorIconsRegular.wallet,
                      onTap: widget.onSpayTap,
                    ),
                    if (widget.onWarrantiesTap != null)
                      _SpayActionChip(
                        label: 'Garansi',
                        icon: PhosphorIconsRegular.shieldCheck,
                        onTap: widget.onWarrantiesTap!,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SpayActionChip extends StatelessWidget {
  const _SpayActionChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.servioText;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.pillAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: ServioColorTokens.onPrimary),
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.caption.copyWith(
                      color: ServioColorTokens.onPrimary,
                      fontWeight: FontWeight.w700,
                    ),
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
