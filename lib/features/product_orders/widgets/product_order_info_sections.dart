import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_photo_preview_art.dart';
import '../../../shared/widgets/shopee_order_detail_cards.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../service_orders/models/product_order_summary_model.dart';
import '../models/product_order_models.dart';

/// Card 2 (`05A`): Verified merchant header, copyable order number, & product line items with flush-right subtotals.
class ProductOrderItemsCard extends StatelessWidget {
  const ProductOrderItemsCard({super.key, required this.order});

  final ProductOrderModel order;

  Future<void> _copyOrderNumber(BuildContext context) async {
    AppMotion.selectionHaptic();
    await Clipboard.setData(ClipboardData(text: order.orderNumber));
    if (!context.mounted) return;
    FloatingToast.show(
      context,
      message: 'Nomor pesanan ${order.orderNumber} disalin',
      type: ToastType.success,
    );
  }

  void _openChat(BuildContext context) {
    AppMotion.lightHaptic();
    Navigator.of(context).pushNamed(
      RouteNames.chatWith(
        orderId: order.id,
        target: order.merchantName,
        partnerId: order.merchantId,
        partnerName: order.merchantName,
        partnerRole: 'merchant',
        organizationId: order.merchantId,
      ),
    );
  }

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
          // Merchant Header + Toko Terverifikasi + inline Chat Toko pill
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colors.skyLight,
                  borderRadius: AppRadius.inputAll,
                  border: Border.all(
                    color: colors.primaryBright.withValues(alpha: 0.25),
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  PhosphorIconsFill.storefront,
                  size: 18,
                  color: colors.primaryBright,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const StatusBadge(
                      label: 'Toko Terverifikasi',
                      icon: PhosphorIconsFill.sealCheck,
                      tone: StatusBadgeTone.success,
                      compact: true,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      order.merchantName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _ChatShopPill(onTap: () => _openChat(context)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          // Sub-header: copyable orderNumber, orderedAtLabel, checkoutGroupId
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        order.orderNumber,
                        style: AppTypography.tabularStyle(
                          textTheme.bodySecondary.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _copyOrderNumber(context),
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      tooltip: 'Salin Nomor Pesanan',
                      icon: Icon(
                        PhosphorIconsRegular.copy,
                        size: 18,
                        color: colors.primaryBright,
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: 2,
                  children: [
                    if (order.orderedAtLabel.isNotEmpty)
                      Text(
                        'Dipesan ${order.orderedAtLabel}',
                        style: textTheme.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    Text(
                      'Checkout ${order.checkoutGroupId.toUpperCase()}',
                      style: AppTypography.tabularStyle(
                        textTheme.caption.copyWith(
                          color: colors.primaryBright,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Barang yang Dipesan (${order.items.length} Item)',
            style: textTheme.caption.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var i = 0; i < order.items.length; i++) ...[
            if (i > 0) Divider(height: AppSpacing.lg, color: colors.border),
            _ProductOrderLineItemRow(item: order.items[i]),
          ],
        ],
      ),
    );
  }
}

class _ChatShopPill extends StatelessWidget {
  const _ChatShopPill({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 40),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.pillAll,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.pillAll,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: colors.skyLight,
              borderRadius: AppRadius.pillAll,
              border: Border.all(
                color: colors.primaryBright.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  PhosphorIconsRegular.chatDots,
                  size: 14,
                  color: colors.primaryBright,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  'Chat Toko',
                  style: textTheme.microLabel.copyWith(
                    color: colors.primaryBright,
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

class _ProductOrderLineItemRow extends StatelessWidget {
  const _ProductOrderLineItemRow({required this.item});

  final ProductOrderLineSummary item;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final variant = item.variantName.trim();
    final sku = item.productId.trim().toUpperCase();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 48,
          height: 48,
          child: ServioPhotoPreviewArt(
            label: item.title,
            kind: ServioPhotoArtKind.product,
            height: 48,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (variant.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceSoft,
                        borderRadius: AppRadius.xsAll,
                        border: Border.all(color: colors.border),
                      ),
                      child: Text(
                        'Varian: $variant',
                        style: textTheme.microLabel.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  if (sku.isNotEmpty)
                    Text(
                      'SKU: $sku',
                      style: AppTypography.tabularStyle(
                        textTheme.microLabel.copyWith(
                          color: colors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${item.quantity} × ${CurrencyFormatter.formatIdr(item.unitPrice)}',
                style: AppTypography.tabularStyle(
                  textTheme.caption.copyWith(color: colors.textSecondary),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          CurrencyFormatter.formatIdr(item.lineTotal),
          textAlign: TextAlign.end,
          style: AppTypography.tabularStyle(
            textTheme.bodySecondary.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

/// Card 3 (`05A`): Complete fee breakdown card using flush-right [ShopeePriceRow] lines.
class ProductOrderFeeBreakdownCard extends StatelessWidget {
  const ProductOrderFeeBreakdownCard({super.key, required this.order});

  final ProductOrderModel order;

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
                  'Rincian Pembayaran',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ShopeePriceRow(
            label: 'Subtotal Produk',
            value: CurrencyFormatter.formatIdr(order.itemsSubtotal),
          ),
          ShopeePriceRow(
            label: 'Ongkos Kirim (~${order.distanceKm.toStringAsFixed(1)} km)',
            value: CurrencyFormatter.formatIdr(order.shippingFee),
          ),
          ShopeePriceRow(
            label: 'Biaya Layanan',
            value: CurrencyFormatter.formatIdr(order.customerServiceFee),
          ),
          ShopeePriceRow(
            label: 'Biaya Payment Gateway',
            value: CurrencyFormatter.formatIdr(order.customerPaymentFee),
          ),
          ShopeePriceRow(
            label: 'Pajak',
            value: CurrencyFormatter.formatIdr(order.customerTax),
          ),
          ShopeePriceRow(
            label: 'Kanal Pembayaran',
            value:
                '${order.paymentChannel.label} (${order.paymentStatus.labelId})',
            isTabular: false,
          ),
          ShopeePriceRow(
            label: 'Waktu Pemesanan',
            value: order.orderedAtLabel.isNotEmpty ? order.orderedAtLabel : '-',
            isTabular: false,
          ),
          ShopeePriceRow(
            label: 'Checkout Grup',
            value: order.checkoutGroupId.toUpperCase(),
            bottomPadding: 0,
          ),
          Divider(height: AppSpacing.lg, color: colors.border),
          ShopeePriceRow(
            label: 'Total Pesanan',
            value: CurrencyFormatter.formatIdr(order.totalAmount),
            isBold: true,
            valueColor: colors.primaryBright,
            bottomPadding: 0,
          ),
        ],
      ),
    );
  }
}
