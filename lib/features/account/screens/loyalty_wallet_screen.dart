import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/account_hub_controller.dart';

/// Loyalty tier, Servio Koin, promo code claim, & voucher catalog (`/loyalty`, `CUST-27`).
class LoyaltyWalletScreen extends StatefulWidget {
  const LoyaltyWalletScreen({super.key, this.controller});

  final AccountHubController? controller;

  @override
  State<LoyaltyWalletScreen> createState() => _LoyaltyWalletScreenState();
}

class _LoyaltyWalletScreenState extends State<LoyaltyWalletScreen> {
  AccountHubController? _ownedController;
  final TextEditingController _promoController = TextEditingController();
  String? _promoErr;

  AccountHubController get _controller =>
      widget.controller ?? (_ownedController ??= AccountHubController());

  @override
  void dispose() {
    _promoController.dispose();
    _ownedController?.dispose();
    super.dispose();
  }

  void _claimCode() {
    final code = _promoController.text.trim();
    if (code.length < 4) {
      setState(() => _promoErr = 'Kode promo minimal 4 karakter');
      return;
    }
    final ok = _controller.claimPromoCode(code);
    if (!ok) {
      setState(() => _promoErr = 'Kode promo sudah diklaim sebelumnya');
      return;
    }
    _promoController.clear();
    setState(() => _promoErr = null);
    FloatingToast.show(
      context,
      message: 'Kode ${code.toUpperCase()} diklaim (+150 Koin)!',
      type: ToastType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FocusedPageScaffold(
      title: 'Servio Koin & Voucher',
      subtitle: 'Tier membership, saldo poin, dan kupon potongan harga',
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final colors = context.servioColors;
          final textTheme = context.servioText;
          final wallet = _controller.loyaltyWallet;
          final coinsText = CurrencyFormatter.formatIdr(
            wallet.coins,
          ).replaceFirst('Rp ', '');

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              GlassContainer(
                tier: GlassTier.solid,
                borderRadius: AppRadius.heroAll,
                padding: AppSpacing.heroPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Member ${wallet.tier.label}',
                            style: textTheme.h3.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                        StatusBadge(
                          label: wallet.tier.label.toUpperCase(),
                          tone: StatusBadgeTone.warning,
                          icon: PhosphorIconsFill.crownSimple,
                          compact: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      '$coinsText Koin',
                      style: AppTypography.tabularStyle(
                        textTheme.displayHero.copyWith(
                          color: colors.primaryBright,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Nilai tukar 1 Koin = Rp 1 · Tukar 1.000 Koin -> Voucher Rp 15rb',
                      style: textTheme.caption.copyWith(
                        color: colors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${wallet.expiringCoins} koin berakhir pada ${wallet.expiringDateLabel}',
                      style: textTheme.caption.copyWith(
                        color: colors.warning,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    LinearProgressIndicator(value: wallet.progressToNextTier),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      wallet.nextTierHint,
                      style: textTheme.microLabel.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ServioButton.outline(
                      key: const ValueKey('loyalty_redeem_points_btn'),
                      label: 'Tukar 1.000 Poin',
                      icon: PhosphorIconsRegular.ticket,
                      onPressed: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (dialogCtx) => AlertDialog(
                            title: const Text('Tukarkan Poin Loyalty?'),
                            content: const Text(
                              'Tukar 1.000 Servio Koin menjadi voucher potongan Rp 15.000 untuk transaksi berikutnya?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.of(dialogCtx).pop(false),
                                child: const Text('Batal'),
                              ),
                              ServioButton.primary(
                                label: 'Tukar Sekarang',
                                isExpanded: false,
                                onPressed: () =>
                                    Navigator.of(dialogCtx).pop(true),
                              ),
                            ],
                          ),
                        );
                        if (confirm != true || !context.mounted) return;
                        final ok = _controller.redeemPointsToVoucher();
                        FloatingToast.show(
                          context,
                          message: ok
                              ? '1.000 Koin ditukar menjadi voucher potongan Rp 15.000!'
                              : 'Koin Anda belum mencukupi untuk penukaran.',
                          type: ok ? ToastType.success : ToastType.warning,
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              GlassContainer(
                tier: GlassTier.solid,
                borderRadius: AppRadius.cardAll,
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Klaim Kode Promo',
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ServioTextField(
                      key: const Key('loyalty_promo_code_field'),
                      controller: _promoController,
                      label: 'Masukkan Kode Promo',
                      hint: 'Contoh: HEMAT50',
                      errorText: _promoErr,
                      prefixIcon: PhosphorIconsRegular.ticket,
                      onChanged: (val) {
                        final upper = val.toUpperCase();
                        if (val != upper) {
                          _promoController.value = TextEditingValue(
                            text: upper,
                            selection: TextSelection.collapsed(
                              offset: upper.length,
                            ),
                          );
                        }
                        if (_promoErr != null) setState(() => _promoErr = null);
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ServioButton.primary(
                      label: 'Klaim Kode',
                      onPressed: _claimCode,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Voucher Saya (${wallet.vouchers.length})',
                style: textTheme.h3.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final voucher in wallet.vouchers) ...[
                GlassContainer(
                  tier: GlassTier.solid,
                  borderRadius: AppRadius.cardAll,
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.xs,
                          children: [
                            Wrap(
                              spacing: AppSpacing.xs,
                              runSpacing: AppSpacing.xs,
                              children: [
                                StatusBadge(
                                  label: voucher.code,
                                  tone: StatusBadgeTone.primary,
                                  compact: true,
                                ),
                                StatusBadge(
                                  label: voucher.domainRestriction,
                                  tone: StatusBadgeTone.info,
                                  compact: true,
                                ),
                              ],
                            ),
                            Text(
                              voucher.validUntilLabel,
                              style: textTheme.microLabel.copyWith(
                                color: colors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        voucher.title,
                        style: textTheme.h3.copyWith(color: colors.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${voucher.discountLabel} · ${voucher.minSpendLabel}',
                        style: textTheme.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ServioButton.outline(
                        label: 'Salin Kode',
                        icon: PhosphorIconsRegular.copy,
                        isExpanded: false,
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: voucher.code));
                          FloatingToast.show(
                            context,
                            message: 'Kode ${voucher.code} disalin.',
                            type: ToastType.success,
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ],
          );
        },
      ),
    );
  }
}
