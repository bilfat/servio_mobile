import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../product_orders/models/product_order_models.dart';

/// Official payment receipt bottom sheet for `PAID` `05A` checkouts (`CUST-18`).
class PaymentReceiptSheet {
  const PaymentReceiptSheet._();

  /// Opens the official receipt sheet with itemized merchant breakdown and totals.
  static Future<void> show(
    BuildContext context, {
    required CheckoutGroupModel checkout,
    required List<ProductOrderModel> orders,
  }) {
    return ServioBottomSheet.show<void>(
      context,
      title: 'Kwitansi Pembayaran',
      subtitle: 'Bukti transaksi resmi SERVIO · ${checkout.checkoutNumber}',
      stickyFooter: ServioButton.primary(
        label: 'Tutup',
        onPressed: () => Navigator.of(context).pop(),
      ),
      child: _OfficialReceiptBody(checkout: checkout, orders: orders),
    );
  }
}

class _OfficialReceiptBody extends StatelessWidget {
  const _OfficialReceiptBody({
    required this.checkout,
    required this.orders,
  });

  final CheckoutGroupModel checkout;
  final List<ProductOrderModel> orders;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.successSubtle,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.success.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Icon(
                PhosphorIconsFill.sealCheck,
                size: 24,
                color: colors.success,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'STATUS: LUNAS',
                      style: textTheme.bodySecondary.copyWith(
                        color: colors.success,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${checkout.checkoutNumber} · ${checkout.paymentChannel.label}',
                      style: textTheme.caption.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ReceiptKeyValueRow(
          label: 'Penerima',
          value: '${checkout.recipientName} (${checkout.recipientPhone})',
        ),
        ReceiptKeyValueRow(
          label: 'Alamat',
          value: checkout.addressStreet,
        ),
        if (orders.isNotEmpty) ...[
          Divider(height: AppSpacing.xl, color: colors.border),
          Text(
            'Rincian Toko & Produk',
            style: textTheme.bodySecondary.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final order in orders) ...[
            Text(
              '${order.merchantName} (${order.orderNumber})',
              style: textTheme.caption.copyWith(
                color: colors.primaryBright,
                fontWeight: FontWeight.w600,
              ),
            ),
            for (final item in order.items)
              ReceiptKeyValueRow(
                label: '${item.quantity}x ${item.title}',
                value: CurrencyFormatter.formatIdr(item.lineTotal),
                isTabularValue: true,
              ),
            const SizedBox(height: AppSpacing.xs),
          ],
        ],
        Divider(height: AppSpacing.xl, color: colors.border),
        ReceiptKeyValueRow(
          label: 'Subtotal Produk',
          value: CurrencyFormatter.formatIdr(checkout.itemsSubtotal),
          isTabularValue: true,
        ),
        ReceiptKeyValueRow(
          label: 'Total Ongkos Kirim',
          value: CurrencyFormatter.formatIdr(checkout.shippingFee),
          isTabularValue: true,
        ),
        ReceiptKeyValueRow(
          label: 'Biaya Layanan',
          value: CurrencyFormatter.formatIdr(checkout.customerServiceFee),
          isTabularValue: true,
        ),
        ReceiptKeyValueRow(
          label: 'Biaya Payment Gateway',
          value: CurrencyFormatter.formatIdr(checkout.customerPaymentFee),
          isTabularValue: true,
        ),
        ReceiptKeyValueRow(
          label: 'Pajak',
          value: CurrencyFormatter.formatIdr(checkout.customerTax),
          isTabularValue: true,
        ),
        Divider(height: AppSpacing.lg, color: colors.border),
        ReceiptKeyValueRow(
          label: 'Total Dibayar',
          value: CurrencyFormatter.formatIdr(checkout.totalAmount),
          isBold: true,
          isTabularValue: true,
        ),
      ],
    );
  }
}

/// Reusable label-value row shared by [PaymentSuccessView] and [PaymentReceiptSheet].
class ReceiptKeyValueRow extends StatelessWidget {
  const ReceiptKeyValueRow({
    super.key,
    required this.label,
    required this.value,
    this.isBold = false,
    this.isTabularValue = false,
  });

  final String label;
  final String value;
  final bool isBold;
  final bool isTabularValue;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final baseValueStyle =
        (isBold ? textTheme.bodyPrimary : textTheme.bodySecondary).copyWith(
          color: isBold ? colors.success : colors.textPrimary,
          fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
        );

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: (isBold ? textTheme.bodyPrimary : textTheme.caption)
                  .copyWith(
                    color: isBold ? colors.textPrimary : colors.textSecondary,
                    fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
                  ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: isTabularValue
                  ? AppTypography.tabularStyle(baseValueStyle)
                  : baseValueStyle,
            ),
          ),
        ],
      ),
    );
  }
}
