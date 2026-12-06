import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/countdown_timer_pill.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../product_orders/models/product_order_models.dart';

/// Header card for `PENDING` product checkout displaying grand total and dual countdowns.
class PaymentPendingHeaderCard extends StatelessWidget {
  const PaymentPendingHeaderCard({
    super.key,
    required this.checkout,
    required this.checkoutRemainingSeconds,
    required this.channelRemainingSeconds,
  });

  final CheckoutGroupModel checkout;
  final int checkoutRemainingSeconds;
  final int channelRemainingSeconds;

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
              const Flexible(
                child: StatusBadge(
                  label: 'Menunggu Pembayaran',
                  tone: StatusBadgeTone.warning,
                  icon: PhosphorIconsRegular.clockCountdown,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                checkout.checkoutNumber,
                style: AppTypography.tabularStyle(
                  textTheme.caption.copyWith(color: colors.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Total Pembayaran',
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: 2),
          Text(
            CurrencyFormatter.formatIdr(checkout.totalAmount),
            style: AppTypography.tabularStyle(
              textTheme.displayHero.copyWith(color: colors.primaryBright),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                CountdownTimerPill(
                  remainingSeconds: checkoutRemainingSeconds,
                  prefixLabel: 'Batas Bayar',
                  tone: StatusBadgeTone.warning,
                ),
                CountdownTimerPill(
                  remainingSeconds: channelRemainingSeconds,
                  prefixLabel: 'Masa Berlaku Channel',
                  tone: StatusBadgeTone.primary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Per-merchant allocation card listing store breakdown, items count, shipping, and subtotal.
class PaymentMerchantAllocationsCard extends StatelessWidget {
  const PaymentMerchantAllocationsCard({
    super.key,
    required this.orders,
  });

  final List<ProductOrderModel> orders;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    if (orders.isEmpty) return const SizedBox.shrink();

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
                PhosphorIconsFill.storefront,
                size: 20,
                color: colors.primaryBright,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Alokasi Per Toko (${orders.length})',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < orders.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            _MerchantAllocationTile(order: orders[i]),
          ],
        ],
      ),
    );
  }
}

class _MerchantAllocationTile extends StatelessWidget {
  const _MerchantAllocationTile({required this.order});

  final ProductOrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  order.merchantName,
                  style: textTheme.bodyPrimary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '${order.totalQuantity} produk',
                style: textTheme.caption.copyWith(color: colors.primaryBright),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${order.orderNumber} · ${order.courier.label}',
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final item in order.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                '• ${item.quantity}x ${item.title}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.caption.copyWith(color: colors.textPrimary),
              ),
            ),
          Divider(height: AppSpacing.lg, color: colors.border),
          _AllocationRow(
            label: 'Subtotal Produk',
            amount: order.itemsSubtotal,
          ),
          _AllocationRow(
            label: 'Ongkos Kirim',
            amount: order.shippingFee,
          ),
        ],
      ),
    );
  }
}

class _AllocationRow extends StatelessWidget {
  const _AllocationRow({required this.label, required this.amount});

  final String label;
  final int amount;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            CurrencyFormatter.formatIdr(amount),
            style: AppTypography.tabularStyle(
              textTheme.caption.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
