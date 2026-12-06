import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../models/product_order_models.dart';
import 'shipment_courier_sections.dart';

/// Shipping recipient address card for `ProductOrderDetailScreen`.
class ProductOrderAddressCard extends StatelessWidget {
  const ProductOrderAddressCard({super.key, required this.order});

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
                PhosphorIconsFill.mapPin,
                size: 20,
                color: colors.primaryBright,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Alamat Pengiriman',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${order.recipientName} · ${order.recipientPhone}',
            style: textTheme.bodySecondary.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${order.addressStreet}, ${order.cityLabel}',
            style: textTheme.bodySecondary.copyWith(
              color: colors.textSecondary,
            ),
          ),
          if (order.merchantNote != null &&
              order.merchantNote!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: colors.surfaceSoft,
                borderRadius: AppRadius.inputAll,
                border: Border.all(color: colors.border),
              ),
              child: Text(
                'Catatan untuk toko: ${order.merchantNote}',
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Merchant & product line items card for `ProductOrderDetailScreen`.
class ProductOrderItemsCard extends StatelessWidget {
  const ProductOrderItemsCard({super.key, required this.order});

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
                PhosphorIconsFill.storefront,
                size: 20,
                color: colors.primaryBright,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  order.merchantName,
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < order.items.length; i++) ...[
            if (i > 0) Divider(height: AppSpacing.lg, color: colors.border),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: colors.skyLight,
                    borderRadius: AppRadius.xsAll,
                    border: Border.all(color: colors.border),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    PhosphorIconsFill.package,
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
                        order.items[i].title,
                        style: textTheme.bodySecondary.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${order.items[i].variantName} · ${order.items[i].quantity} × ${CurrencyFormatter.formatIdr(order.items[i].unitPrice)}',
                        style: AppTypography.tabularStyle(
                          textTheme.caption.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  CurrencyFormatter.formatIdr(order.items[i].lineTotal),
                  style: AppTypography.tabularStyle(
                    textTheme.bodySecondary.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Courier, driver contact, distance, & tracking code card.
class ProductOrderShippingCard extends StatelessWidget {
  const ProductOrderShippingCard({
    super.key,
    required this.order,
    required this.onOpenTracking,
  });

  final ProductOrderModel order;
  final VoidCallback onOpenTracking;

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
              Icon(PhosphorIconsFill.truck, size: 20, color: colors.info),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Informasi Pengiriman',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _InfoRow(label: 'Metode Kurir', value: order.courier.label),
          _InfoRow(
            label: 'Jarak Pengiriman',
            value: '${order.distanceKm.toStringAsFixed(1)} km',
            tabular: true,
          ),
          if (order.courierDriverName != null)
            _InfoRow(
              label: 'Nama Kurir',
              value: order.courierDriverPhone != null
                  ? '${order.courierDriverName} (${order.courierDriverPhone})'
                  : order.courierDriverName!,
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nomor Resi',
                      style: textTheme.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    Text(
                      order.trackingCode,
                      style: AppTypography.tabularStyle(
                        textTheme.bodySecondary.copyWith(
                          color: colors.primaryBright,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () async {
                  AppMotion.selectionHaptic();
                  await Clipboard.setData(
                    ClipboardData(text: order.trackingCode),
                  );
                  if (!context.mounted) return;
                  FloatingToast.show(
                    context,
                    message: 'Resi ${order.trackingCode} disalin',
                    type: ToastType.success,
                  );
                },
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                tooltip: 'Salin Nomor Resi',
                icon: Icon(
                  PhosphorIconsRegular.copy,
                  size: 18,
                  color: colors.primaryBright,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ShipmentCourierSections(order: order, compact: true),
          if (order.failedAttempts.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            DeliveryAttemptsCard(attempts: order.failedAttempts),
          ],
          const SizedBox(height: AppSpacing.sm),
          ServioButton.outline(
            label: 'Lacak Pengiriman',
            icon: PhosphorIconsRegular.mapPinLine,
            onPressed: onOpenTracking,
          ),
        ],
      ),
    );
  }
}

/// Complete `05A` fee breakdown card (`itemsSubtotal`, `shippingFee`, `customerServiceFee`, `customerPaymentFee`, `customerTax`, `totalAmount`).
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
          _InfoRow(
            label: 'Kanal Pembayaran',
            value:
                '${order.paymentChannel.label} (${order.paymentStatus.labelId})',
          ),
          _InfoRow(
            label: 'Subtotal Produk',
            value: CurrencyFormatter.formatIdr(order.itemsSubtotal),
            tabular: true,
          ),
          _InfoRow(
            label: 'Ongkos Kirim',
            value: CurrencyFormatter.formatIdr(order.shippingFee),
            tabular: true,
          ),
          _InfoRow(
            label: 'Biaya Layanan',
            value: CurrencyFormatter.formatIdr(order.customerServiceFee),
            tabular: true,
          ),
          _InfoRow(
            label: 'Biaya Payment Gateway',
            value: CurrencyFormatter.formatIdr(order.customerPaymentFee),
            tabular: true,
          ),
          _InfoRow(
            label: 'Pajak',
            value: CurrencyFormatter.formatIdr(order.customerTax),
            tabular: true,
          ),
          Divider(height: AppSpacing.lg, color: colors.border),
          _InfoRow(
            label: 'Total Pesanan',
            value: CurrencyFormatter.formatIdr(order.totalAmount),
            tabular: true,
            isHighlight: true,
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.tabular = false,
    this.isHighlight = false,
  });

  final String label;
  final String value;
  final bool tabular;
  final bool isHighlight;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final valueStyle =
        (isHighlight ? textTheme.h3 : textTheme.bodySecondary).copyWith(
          color: isHighlight ? colors.primaryBright : colors.textPrimary,
          fontWeight: isHighlight ? FontWeight.w700 : FontWeight.w600,
        );

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: (isHighlight ? textTheme.bodyPrimary : textTheme.caption)
                  .copyWith(
                    color: isHighlight
                        ? colors.textPrimary
                        : colors.textSecondary,
                    fontWeight: isHighlight ? FontWeight.w700 : FontWeight.w500,
                  ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: tabular
                  ? AppTypography.tabularStyle(valueStyle)
                  : valueStyle,
            ),
          ),
        ],
      ),
    );
  }
}
