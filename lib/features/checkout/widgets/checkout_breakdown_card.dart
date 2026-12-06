import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../product_orders/models/product_order_enums.dart';

/// Clickable payment channel selector summary card inside [ProductCheckoutScreen].
class CheckoutPaymentChannelCard extends StatelessWidget {
  const CheckoutPaymentChannelCard({
    super.key,
    required this.selectedChannel,
    required this.onTap,
  });

  final ProductPaymentChannel selectedChannel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.cardAll,
        child: InkWell(
          key: const ValueKey('checkout_payment_channel_selector'),
          onTap: onTap,
          borderRadius: AppRadius.cardAll,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: AppSpacing.cardPadding,
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.skyLight,
                      borderRadius: AppRadius.inputAll,
                      border: Border.all(color: colors.border),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      selectedChannel == ProductPaymentChannel.qris
                          ? PhosphorIconsFill.qrCode
                          : PhosphorIconsFill.bank,
                      size: 20,
                      color: colors.primaryBright,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Metode Pembayaran',
                          style: textTheme.caption.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          selectedChannel.label,
                          style: textTheme.h3.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Biaya gateway: ${CurrencyFormatter.formatIdr(selectedChannel.gatewayFee)}',
                          style: AppTypography.tabularStyle(
                            textTheme.caption.copyWith(
                              color: colors.primaryBright,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Icon(
                    PhosphorIconsRegular.caretRight,
                    size: 18,
                    color: colors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Live checkout cost breakdown card matching [ProductCheckoutBuilder] calculations.
class CheckoutBreakdownCard extends StatelessWidget {
  const CheckoutBreakdownCard({
    super.key,
    required this.itemsSubtotal,
    required this.shippingTotal,
    required this.serviceFee,
    required this.gatewayFee,
    required this.tax,
    required this.grandTotal,
  });

  final int itemsSubtotal;
  final int shippingTotal;
  final int serviceFee;
  final int gatewayFee;
  final int tax;
  final int grandTotal;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                PhosphorIconsFill.receipt,
                size: 20,
                color: colors.primaryBright,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Rincian Biaya',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _BreakdownRow(label: 'Subtotal Produk', amount: itemsSubtotal),
          _BreakdownRow(label: 'Total Ongkos Kirim', amount: shippingTotal),
          _BreakdownRow(label: 'Biaya Layanan', amount: serviceFee),
          _BreakdownRow(label: 'Biaya Payment Gateway', amount: gatewayFee),
          _BreakdownRow(label: 'Pajak', amount: tax),
          Divider(height: AppSpacing.xl, color: colors.border),
          _BreakdownRow(label: 'Grand Total', amount: grandTotal, isBold: true),
        ],
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.label,
    required this.amount,
    this.isBold = false,
  });

  final String label;
  final int amount;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: (isBold ? textTheme.bodyPrimary : textTheme.bodySecondary)
                  .copyWith(
                    color: isBold ? colors.textPrimary : colors.textSecondary,
                    fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
                  ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Text(
              CurrencyFormatter.formatIdr(amount),
              textAlign: TextAlign.end,
              style: AppTypography.tabularStyle(
                (isBold ? textTheme.bodyPrimary : textTheme.bodySecondary)
                    .copyWith(
                      color: isBold ? colors.primaryBright : colors.textPrimary,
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

/// Sticky bottom bar for [ProductCheckoutScreen] displaying grand total and pay CTA.
class CheckoutStickyPayBar extends StatelessWidget {
  const CheckoutStickyPayBar({
    super.key,
    required this.grandTotal,
    required this.onPay,
  });

  final int grandTotal;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Text(
                  'Total Pembayaran',
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                Text(
                  CurrencyFormatter.formatIdr(grandTotal),
                  style: AppTypography.tabularStyle(
                    textTheme.h2.copyWith(color: colors.primaryBright),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ServioButton.primary(
            label: 'Buat Pesanan & Bayar',
            useBrandGradient: true,
            onPressed: onPay,
          ),
        ],
      ),
    );
  }
}
