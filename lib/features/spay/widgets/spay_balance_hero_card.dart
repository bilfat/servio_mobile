import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/spay_wallet_controller.dart';

/// Hero card, `REFUND_ONLY` Sky disclaimer, balance mask toggle, and 3 KPI cards (`CUST-21`).
class SPayBalanceHeroCard extends StatelessWidget {
  const SPayBalanceHeroCard({
    super.key,
    required this.availableBalance,
    required this.pendingRefundTotal,
    required this.withdrawalLocked,
    required this.hasVerifiedBank,
    required this.isBalanceHidden,
    required this.onToggleHidden,
    required this.onWithdrawTap,
  });

  final int availableBalance;
  final int pendingRefundTotal;
  final int withdrawalLocked;
  final bool hasVerifiedBank;
  final bool isBalanceHidden;
  final VoidCallback onToggleHidden;
  final VoidCallback onWithdrawTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;
    final textTheme = context.servioText;
    final canWithdraw =
        availableBalance >= SPayWalletController.minWithdrawalAmount;

    final String? blockedNotice;
    if (!canWithdraw) {
      blockedNotice =
          'Minimal penarikan ${CurrencyFormatter.formatIdr(SPayWalletController.minWithdrawalAmount)}. '
          'Saldo refund akan terakumulasi otomatis.';
    } else if (!hasVerifiedBank) {
      blockedNotice =
          'Belum ada rekening terverifikasi. Tambahkan langsung saat tarik dana.';
    } else {
      blockedNotice = null;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _RefundOnlyDisclaimerBanner(),
        const SizedBox(height: AppSpacing.md),
        Container(
          key: const ValueKey('spay_hero_gradient_card'),
          decoration: BoxDecoration(
            gradient: ServioColorTokens.spayGradient,
            borderRadius: AppRadius.heroAll,
            boxShadow: AppShadows.md(isDark),
          ),
          padding: AppSpacing.heroPadding,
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
                          width: 36,
                          height: 36,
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
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        _HeroFrostedPill(
                          icon: PhosphorIconsFill.shieldCheck,
                          label: 'Escrow Terproteksi',
                        ),
                        const _HeroFrostedPill(label: 'REFUND ONLY'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: AppSpacing.cardPadding,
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
                    Text(
                      'Saldo Tersedia untuk Penarikan',
                      style: textTheme.caption.copyWith(
                        color: ServioColorTokens.onPrimary.withValues(
                          alpha: 0.88,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              isBalanceHidden
                                  ? 'Rp ••••••'
                                  : CurrencyFormatter.formatIdr(
                                      availableBalance,
                                    ),
                              style: AppTypography.tabularStyle(
                                textTheme.displayHero.copyWith(
                                  color: ServioColorTokens.onPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: onToggleHidden,
                          tooltip: isBalanceHidden
                              ? 'Tampilkan saldo'
                              : 'Sembunyikan saldo',
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          icon: Icon(
                            isBalanceHidden
                                ? PhosphorIconsRegular.eyeSlash
                                : PhosphorIconsRegular.eye,
                            size: 22,
                            color: ServioColorTokens.onPrimary,
                          ),
                        ),
                      ],
                    ),
                    if (withdrawalLocked > 0) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: [
                          Icon(
                            PhosphorIconsRegular.lockKey,
                            size: 16,
                            color: colors.warning,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              '${CurrencyFormatter.formatIdr(withdrawalLocked)} sedang dalam proses pencairan',
                              style: AppTypography.tabularStyle(
                                textTheme.caption.copyWith(
                                  color: ServioColorTokens.onPrimary.withValues(
                                    alpha: 0.90,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              ServioButton.outline(
                label: 'Tarik ke Rekening Bank',
                icon: PhosphorIconsBold.bank,
                onPressed: canWithdraw ? onWithdrawTap : null,
              ),
              if (blockedNotice != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  blockedNotice,
                  style: textTheme.caption.copyWith(
                    color: ServioColorTokens.onPrimary.withValues(alpha: 0.88),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _SPayKpiRow(
          availableBalance: availableBalance,
          pendingRefundTotal: pendingRefundTotal,
          withdrawalLocked: withdrawalLocked,
          isBalanceHidden: isBalanceHidden,
        ),
      ],
    );
  }
}

class _HeroFrostedPill extends StatelessWidget {
  const _HeroFrostedPill({required this.label, this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.servioText;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: ServioColorTokens.onPrimary.withValues(alpha: 0.16),
        borderRadius: AppRadius.pillAll,
        border: Border.all(
          color: ServioColorTokens.onPrimary.withValues(alpha: 0.26),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: ServioColorTokens.onPrimary),
            const SizedBox(width: AppSpacing.xs),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.microLabel.copyWith(
                color: ServioColorTokens.onPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RefundOnlyDisclaimerBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.skyLight,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.primaryBright.withValues(alpha: 0.22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            PhosphorIconsFill.shieldCheck,
            size: 20,
            color: colors.primaryBright,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dompet Khusus Pengembalian Dana',
                  style: textTheme.caption.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Saldo S-Pay hanya menerima pengembalian dana dari pembatalan '
                  'order atau klaim After-Sales. Tidak mendukung pengisian ulang '
                  'maupun pembayaran belanja.',
                  style: textTheme.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SPayKpiRow extends StatelessWidget {
  const _SPayKpiRow({
    required this.availableBalance,
    required this.pendingRefundTotal,
    required this.withdrawalLocked,
    required this.isBalanceHidden,
  });

  final int availableBalance;
  final int pendingRefundTotal;
  final int withdrawalLocked;
  final bool isBalanceHidden;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compactWidth = constraints.maxWidth < 340;
        final cards = [
          _KpiStatCard(
            label: 'Saldo Tersedia',
            value: isBalanceHidden
                ? 'Rp ••••'
                : CurrencyFormatter.formatIdr(availableBalance),
            tone: StatusBadgeTone.success,
          ),
          _KpiStatCard(
            label: 'Refund Diproses',
            value: CurrencyFormatter.formatIdr(pendingRefundTotal),
            tone: StatusBadgeTone.info,
          ),
          _KpiStatCard(
            label: 'Sedang Ditarik',
            value: CurrencyFormatter.formatIdr(withdrawalLocked),
            tone: StatusBadgeTone.warning,
          ),
        ];

        if (compactWidth) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              cards[0],
              const SizedBox(height: AppSpacing.sm),
              cards[1],
              const SizedBox(height: AppSpacing.sm),
              cards[2],
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: cards[0]),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: cards[1]),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: cards[2]),
          ],
        );
      },
    );
  }
}

class _KpiStatCard extends StatelessWidget {
  const _KpiStatCard({
    required this.label,
    required this.value,
    required this.tone,
  });

  final String label;
  final String value;
  final StatusBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;
    final textTheme = context.servioText;
    final palette = StatusBadge.resolveToneColors(colors, tone);

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: AppRadius.inputAll,
        border: Border.all(
          color: palette.foreground.withValues(alpha: 0.22),
        ),
        boxShadow: AppShadows.card(isDark),
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.microLabel.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: AppSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: AppTypography.tabularStyle(
                textTheme.bodySecondary.copyWith(
                  color: palette.foreground,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
