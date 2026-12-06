import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../features/auth/models/app_user.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';

/// Authenticated Customer S-Pay Refund wallet & Loyalty strip (`CUST-01`).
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
  bool _isBalanceHidden = false;

  String _formatPoints(int points) {
    final formatted = CurrencyFormatter.formatIdr(points).replaceFirst('Rp ', '');
    return '$formatted Poin';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final tierLabel = widget.user?.loyaltyTier ?? 'Gold';
    final balanceText = _isBalanceHidden
        ? 'Rp ••••••'
        : CurrencyFormatter.formatIdr(widget.spayBalance);

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: widget.onSpayTap,
                  borderRadius: AppRadius.inputAll,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Row(
                      children: [
                        Image.asset(
                          'assets/images/logo_spay.png',
                          width: 32,
                          height: 32,
                          fit: BoxFit.contain,
                          semanticLabel: 'Logo S-Pay',
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'S-Pay Refund',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.caption.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                              Text(
                                balanceText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.tabularStyle(
                                  textTheme.h3.copyWith(
                                    color: colors.textPrimary,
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
              IconButton(
                key: const ValueKey('spay_eye_toggle'),
                onPressed: () {
                  setState(() => _isBalanceHidden = !_isBalanceHidden);
                },
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                tooltip: _isBalanceHidden
                    ? 'Tampilkan saldo S-Pay'
                    : 'Sembunyikan saldo S-Pay',
                icon: Icon(
                  _isBalanceHidden
                      ? PhosphorIconsRegular.eyeSlash
                      : PhosphorIconsRegular.eye,
                  size: 20,
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          Divider(height: AppSpacing.md, color: colors.border),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              InkWell(
                onTap: widget.onLoyaltyTap,
                borderRadius: AppRadius.pillAll,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    widthFactor: 1.0,
                    heightFactor: 1.0,
                    child: StatusBadge(
                      label: '${_formatPoints(widget.loyaltyPoints)} · $tierLabel',
                      icon: PhosphorIconsFill.crown,
                      tone: StatusBadgeTone.warning,
                    ),
                  ),
                ),
              ),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  _ShortcutChip(
                    label: 'Mutasi S-Pay',
                    icon: PhosphorIconsRegular.wallet,
                    onTap: widget.onSpayTap,
                  ),
                  if (widget.onWarrantiesTap != null)
                    _ShortcutChip(
                      label: 'Garansi',
                      icon: PhosphorIconsRegular.shieldCheck,
                      onTap: widget.onWarrantiesTap!,
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ShortcutChip extends StatelessWidget {
  const _ShortcutChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.pillAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: colors.primaryBright),
              const SizedBox(width: AppSpacing.xs),
              Text(
                label,
                style: textTheme.caption.copyWith(
                  color: colors.primaryBright,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
