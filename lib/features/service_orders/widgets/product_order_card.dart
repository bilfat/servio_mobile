import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/product_order_summary_model.dart';

/// Order summary card for `Pesanan Barang` (`05A`) in `OrdersHubTab` (`CUST-12`).
class ProductOrderCard extends StatelessWidget {
  const ProductOrderCard({
    super.key,
    required this.order,
    this.onTap,
    this.onQuickAction,
    this.quickActionLabel,
    this.quickActionIcon,
  });

  final ProductOrderSummaryModel order;
  final VoidCallback? onTap;
  final VoidCallback? onQuickAction;
  final String? quickActionLabel;
  final IconData? quickActionIcon;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final primaryItem = order.items.isNotEmpty ? order.items.first : null;
    final cta = _resolveQuickAction();

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.cardAll,
        child: InkWell(
          onTap: onTap ?? () => _showOrderSummarySheet(context),
          borderRadius: AppRadius.cardAll,
          child: Padding(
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
                      Text(
                        order.orderNumber,
                        style: AppTypography.tabularStyle(
                          textTheme.caption.copyWith(
                            color: colors.textMuted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      StatusBadge(
                        label: order.status.labelId,
                        tone: _resolveTone(),
                        icon: _resolveStatusIcon(),
                        compact: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: colors.skyLight,
                        borderRadius: AppRadius.inputAll,
                        border: Border.all(color: colors.border),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        PhosphorIconsFill.package,
                        size: 22,
                        color: colors.primaryBright,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            primaryItem?.title ?? 'Pesanan Produk SERVIO',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.h3.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          if (primaryItem != null)
                            Text(
                              order.items.length > 1
                                  ? '${primaryItem.variantName} · ${primaryItem.quantity}x (+${order.items.length - 1} item lainnya)'
                                  : '${primaryItem.variantName} · ${primaryItem.quantity}x',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySecondary.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '${order.merchantName} · ${order.courierName}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.caption.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Divider(height: AppSpacing.lg, color: colors.border),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total (${order.totalQuantity} barang)',
                            style: textTheme.microLabel.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            CurrencyFormatter.formatIdr(order.totalAmount),
                            style: AppTypography.tabularStyle(
                              textTheme.h3.copyWith(
                                color: colors.primaryBright,
                              ),
                            ),
                          ),
                        ],
                      ),
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Material(
                          type: MaterialType.transparency,
                          borderRadius: AppRadius.inputAll,
                          child: Ink(
                            decoration: BoxDecoration(
                              color: cta.isPrimary
                                  ? colors.primary
                                  : colors.surfaceSoft,
                              borderRadius: AppRadius.inputAll,
                              border: cta.isPrimary
                                  ? null
                                  : Border.all(color: colors.border),
                            ),
                            child: InkWell(
                              onTap:
                                  onQuickAction ??
                                  () => _showOrderSummarySheet(context),
                              borderRadius: AppRadius.inputAll,
                              child: Center(
                                widthFactor: 1.0,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: AppSpacing.sm,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        quickActionIcon ?? cta.icon,
                                        size: 16,
                                        color: cta.isPrimary
                                            ? ServioColorTokens.onPrimary
                                            : colors.primaryBright,
                                      ),
                                      const SizedBox(width: AppSpacing.xs),
                                      Text(
                                        quickActionLabel ?? cta.label,
                                        maxLines: 1,
                                        style: textTheme.caption.copyWith(
                                          color: cta.isPrimary
                                              ? ServioColorTokens.onPrimary
                                              : colors.primaryBright,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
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
    );
  }

  StatusBadgeTone _resolveTone() => switch (order.status) {
    ProductOrderStatus.belumBayar => StatusBadgeTone.warning,
    ProductOrderStatus.diproses => StatusBadgeTone.primary,
    ProductOrderStatus.dikirim => StatusBadgeTone.info,
    ProductOrderStatus.tiba => StatusBadgeTone.success,
    ProductOrderStatus.selesai => StatusBadgeTone.success,
    ProductOrderStatus.batal => StatusBadgeTone.error,
    ProductOrderStatus.penilaian => StatusBadgeTone.secondary,
  };

  IconData _resolveStatusIcon() => switch (order.status) {
    ProductOrderStatus.belumBayar => PhosphorIconsFill.creditCard,
    ProductOrderStatus.diproses => PhosphorIconsFill.package,
    ProductOrderStatus.dikirim => PhosphorIconsFill.truck,
    ProductOrderStatus.tiba => PhosphorIconsFill.mapPin,
    ProductOrderStatus.selesai => PhosphorIconsFill.checkCircle,
    ProductOrderStatus.batal => PhosphorIconsFill.xCircle,
    ProductOrderStatus.penilaian => PhosphorIconsFill.star,
  };

  ({String label, IconData icon, bool isPrimary}) _resolveQuickAction() =>
      switch (order.status) {
        ProductOrderStatus.belumBayar => (
          label: 'Bayar Sekarang',
          icon: PhosphorIconsRegular.creditCard,
          isPrimary: true,
        ),
        ProductOrderStatus.diproses => (
          label: 'Lihat Detail',
          icon: PhosphorIconsRegular.caretRight,
          isPrimary: false,
        ),
        ProductOrderStatus.dikirim => (
          label: 'Lacak Paket',
          icon: PhosphorIconsRegular.truck,
          isPrimary: true,
        ),
        ProductOrderStatus.tiba => (
          label: 'Konfirmasi Terima',
          icon: PhosphorIconsRegular.checkCircle,
          isPrimary: true,
        ),
        ProductOrderStatus.selesai || ProductOrderStatus.penilaian => (
          label: order.isReviewed ? 'Lihat Detail' : 'Beri Nilai',
          icon: order.isReviewed
              ? PhosphorIconsRegular.caretRight
              : PhosphorIconsRegular.star,
          isPrimary: !order.isReviewed,
        ),
        ProductOrderStatus.batal => (
          label: 'Lihat Detail',
          icon: PhosphorIconsRegular.caretRight,
          isPrimary: false,
        ),
      };

  Future<void> _showOrderSummarySheet(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            0,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Ringkasan ${order.orderNumber}',
                style: textTheme.h2.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${order.merchantName} · Resi: ${order.trackingCode}',
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.md),
              for (final item in order.items) ...[
                Text(
                  '${item.title} (${item.variantName}) × ${item.quantity}',
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
              const SizedBox(height: AppSpacing.md),
              ServioButton.primary(
                label: 'Tutup',
                onPressed: () => Navigator.of(sheetContext).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
