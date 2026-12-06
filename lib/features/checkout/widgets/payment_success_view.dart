import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../product_orders/models/product_order_models.dart';
import 'payment_receipt_sheet.dart';

/// Paid confirmation view rendered on [ProductPaymentScreen] when checkout is `PAID` (`CUST-18`).
class PaymentSuccessView extends StatefulWidget {
  const PaymentSuccessView({
    super.key,
    required this.checkout,
    required this.orders,
  });

  final CheckoutGroupModel checkout;
  final List<ProductOrderModel> orders;

  @override
  State<PaymentSuccessView> createState() => _PaymentSuccessViewState();
}

class _PaymentSuccessViewState extends State<PaymentSuccessView> {
  int _resendCount = 0;

  void _navigateToOrders(BuildContext context) {
    final targetRoute = widget.orders.isNotEmpty
        ? RouteNames.productOrderDetail(widget.orders.first.id)
        : RouteNames.customerOrders;
    Navigator.of(context).pushNamed(targetRoute);
  }

  void _resendEmailReceipt() {
    setState(() => _resendCount++);
    FloatingToast.show(
      context,
      message:
          'Struk email resmi ${widget.checkout.checkoutNumber} berhasil dikirim ulang.',
      type: ToastType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final checkout = widget.checkout;
    final orders = widget.orders;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      children: [
        GlassContainer(
          tier: GlassTier.solid,
          borderRadius: AppRadius.heroAll,
          padding: AppSpacing.heroPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: colors.successSubtle,
                      borderRadius: AppRadius.inputAll,
                      border: Border.all(
                        color: colors.success.withValues(alpha: 0.3),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      PhosphorIconsFill.checkCircle,
                      size: 28,
                      color: colors.success,
                    ),
                  ),
                  const StatusBadge(
                    label: 'Lunas',
                    tone: StatusBadgeTone.success,
                    icon: PhosphorIconsFill.checkCircle,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Pembayaran Berhasil!',
                style: textTheme.h1.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Pesanan produk Anda telah dikonfirmasi dan diteruskan ke masing-masing toko.',
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              Divider(height: AppSpacing.xl, color: colors.border),
              ReceiptKeyValueRow(
                label: 'Referensi Pembayaran',
                value: checkout.checkoutNumber,
              ),
              ReceiptKeyValueRow(
                label: 'Metode Pembayaran',
                value: checkout.paymentChannel.label,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Total Dibayar',
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: 2),
              Text(
                CurrencyFormatter.formatIdr(checkout.totalAmount),
                style: AppTypography.tabularStyle(
                  textTheme.displayHero.copyWith(color: colors.success),
                ),
              ),
            ],
          ),
        ),
        if (orders.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          GlassContainer(
            tier: GlassTier.solid,
            borderRadius: AppRadius.cardAll,
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pesanan Per Toko (${orders.length})',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.sm),
                for (var i = 0; i < orders.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.sm),
                  _MerchantOrderLinkTile(order: orders[i]),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Lihat Pesanan Saya',
          icon: PhosphorIconsRegular.receipt,
          useBrandGradient: true,
          onPressed: () => _navigateToOrders(context),
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioButton.outline(
          label: 'Lihat Kwitansi',
          icon: PhosphorIconsRegular.fileText,
          onPressed: () => PaymentReceiptSheet.show(
            context,
            checkout: checkout,
            orders: orders,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        GlassContainer(
          key: const ValueKey('payment_email_receipt_status_card'),
          tier: GlassTier.solid,
          borderRadius: AppRadius.cardAll,
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  Text(
                    'Struk Email Resmi',
                    style: textTheme.bodyPrimary.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  StatusBadge(
                    label: _resendCount > 0
                        ? 'Dikirim Ulang (${_resendCount}x)'
                        : 'Terkirim',
                    tone: StatusBadgeTone.success,
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Salinan bukti transaksi resmi dikirim ke email terdaftar untuk keperluan klaim garansi & arsip.',
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.sm),
              ServioButton.outline(
                key: const ValueKey('resend_email_receipt_btn'),
                label: 'Kirim Ulang Struk Email',
                icon: PhosphorIconsRegular.envelopeSimple,
                onPressed: _resendEmailReceipt,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MerchantOrderLinkTile extends StatelessWidget {
  const _MerchantOrderLinkTile({required this.order});

  final ProductOrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Material(
      type: MaterialType.transparency,
      borderRadius: AppRadius.inputAll,
      child: InkWell(
        onTap: () => Navigator.of(
          context,
        ).pushNamed(RouteNames.productOrderDetail(order.id)),
        borderRadius: AppRadius.inputAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.surfaceSubtle,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.merchantName,
                        style: textTheme.bodyPrimary.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${order.orderNumber} · ${order.totalQuantity} item · ${order.courier.label}',
                        style: textTheme.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      CurrencyFormatter.formatIdr(order.totalAmount),
                      style: AppTypography.tabularStyle(
                        textTheme.bodySecondary.copyWith(
                          color: colors.primaryBright,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Icon(
                      PhosphorIconsRegular.caretRight,
                      size: 16,
                      color: colors.textSecondary,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
