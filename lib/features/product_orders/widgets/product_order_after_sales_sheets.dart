import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../after_sales/controllers/after_sales_controller.dart';
import '../../after_sales/models/after_sales_enums.dart';
import '../../checkout/widgets/payment_receipt_sheet.dart';
import '../controllers/product_order_controller.dart';
import '../models/product_order_models.dart';
import 'shipment_manifest_timeline.dart';

export 'product_order_review_modal.dart';

/// Opens `ConfirmDeliveredModal` to mark a `DELIVERED` order as `COMPLETED`.
Future<bool?> showConfirmDeliveredModal(
  BuildContext context, {
  required ProductOrderController controller,
  required ProductOrderModel order,
}) {
  return ServioBottomSheet.show<bool>(
    context,
    title: 'Konfirmasi Penerimaan Barang',
    subtitle: '${order.orderNumber} · ${order.merchantName}',
    child: ConfirmDeliveredModal(controller: controller, order: order),
  );
}

/// Opens `ReceiptModal` displaying official payment breakdown for [order].
Future<void> showReceiptModal(
  BuildContext context, {
  required ProductOrderModel order,
  CheckoutGroupModel? checkout,
}) {
  return ServioBottomSheet.show<void>(
    context,
    title: 'Kwitansi Pembayaran',
    subtitle: 'Bukti transaksi resmi SERVIO · ${order.orderNumber}',
    stickyFooter: ServioButton.primary(
      label: 'Tutup',
      onPressed: () => Navigator.of(context).pop(),
    ),
    child: ReceiptModal(order: order, checkout: checkout),
  );
}

/// Opens `TrackingModal` showing checkpoint summary + link to `/tracking/shipment/:id`.
Future<void> showTrackingModal(
  BuildContext context, {
  required ProductOrderModel order,
}) {
  return ServioBottomSheet.show<void>(
    context,
    title: 'Ringkasan Pengiriman',
    subtitle: '${order.courier.label} · Resi ${order.trackingCode}',
    child: TrackingModal(order: order),
  );
}

/// Opens `WarrantyClaimModal` for `DELIVERED` / `COMPLETED` orders.
Future<bool?> showWarrantyClaimModal(
  BuildContext context, {
  required ProductOrderController controller,
  required ProductOrderModel order,
}) {
  return ServioBottomSheet.show<bool>(
    context,
    title: 'Klaim Garansi Produk',
    subtitle: '${order.orderNumber} · ${order.merchantName}',
    child: WarrantyClaimModal(controller: controller, order: order),
  );
}

/// Modal 4: Customer confirmation of `DELIVERED` receipt prior to 48h auto-complete.
class ConfirmDeliveredModal extends StatelessWidget {
  const ConfirmDeliveredModal({
    super.key,
    required this.controller,
    required this.order,
  });

  final ProductOrderController controller;
  final ProductOrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.successSubtle,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.success.withValues(alpha: 0.3)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                PhosphorIconsFill.checkCircle,
                size: 22,
                color: colors.success,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Pastikan seluruh barang sudah diterima dalam kondisi baik. Jika tidak dikonfirmasi, pesanan otomatis selesai dalam 48 jam.',
                  style: textTheme.caption.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Ya, Barang Sudah Diterima',
          icon: PhosphorIconsRegular.checkCircle,
          onPressed: () async {
            AppMotion.mediumHaptic();
            final updated = controller.hasRemoteSupport
                ? await controller.confirmDeliveredRemote(order.id)
                : controller.confirmDelivered(order.id);
            if (!context.mounted) return;
            if (updated == null) {
              FloatingToast.show(
                context,
                message: 'Gagal mengonfirmasi penerimaan pesanan.',
                type: ToastType.error,
              );
              return;
            }
            FloatingToast.show(
              context,
              message: 'Pesanan selesai! Silakan beri ulasan produk.',
              type: ToastType.success,
            );
            Navigator.of(context).pop(true);
          },
        ),
      ],
    );
  }
}

/// Modal 5: Official payment receipt modal reusing [ReceiptKeyValueRow].
class ReceiptModal extends StatelessWidget {
  const ReceiptModal({super.key, required this.order, this.checkout});

  final ProductOrderModel order;
  final CheckoutGroupModel? checkout;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final refCode = checkout?.checkoutNumber ?? order.checkoutGroupId;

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
                      '$refCode · ${order.paymentChannel.label}',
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
          value: '${order.recipientName} (${order.recipientPhone})',
        ),
        ReceiptKeyValueRow(label: 'Toko', value: order.merchantName),
        Divider(height: AppSpacing.xl, color: colors.border),
        for (final item in order.items)
          ReceiptKeyValueRow(
            label: '${item.quantity}x ${item.title}',
            value: CurrencyFormatter.formatIdr(item.lineTotal),
            isTabularValue: true,
          ),
        Divider(height: AppSpacing.xl, color: colors.border),
        ReceiptKeyValueRow(
          label: 'Subtotal Produk',
          value: CurrencyFormatter.formatIdr(order.itemsSubtotal),
          isTabularValue: true,
        ),
        ReceiptKeyValueRow(
          label: 'Ongkos Kirim',
          value: CurrencyFormatter.formatIdr(order.shippingFee),
          isTabularValue: true,
        ),
        ReceiptKeyValueRow(
          label: 'Biaya Layanan',
          value: CurrencyFormatter.formatIdr(order.customerServiceFee),
          isTabularValue: true,
        ),
        ReceiptKeyValueRow(
          label: 'Biaya Payment Gateway',
          value: CurrencyFormatter.formatIdr(order.customerPaymentFee),
          isTabularValue: true,
        ),
        ReceiptKeyValueRow(
          label: 'Pajak',
          value: CurrencyFormatter.formatIdr(order.customerTax),
          isTabularValue: true,
        ),
        Divider(height: AppSpacing.lg, color: colors.border),
        ReceiptKeyValueRow(
          label: 'Total Dibayar',
          value: CurrencyFormatter.formatIdr(order.totalAmount),
          isBold: true,
          isTabularValue: true,
        ),
      ],
    );
  }
}

/// Modal 6: Shipment checkpoint summary + deep link to `/tracking/shipment/:id`.
class TrackingModal extends StatelessWidget {
  const TrackingModal({super.key, required this.order});

  final ProductOrderModel order;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ShipmentManifestTimeline(
          checkpoints: order.checkpoints,
          title: 'Checkpoint Terkini',
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Lihat Tracking Lengkap',
          icon: PhosphorIconsRegular.arrowSquareOut,
          onPressed: () {
            Navigator.of(context).pop();
            Navigator.of(
              context,
            ).pushNamed(RouteNames.shipmentTracking(order.shipmentId));
          },
        ),
      ],
    );
  }
}

/// Modal 8: Product warranty claim submission with link to `/warranties`.
class WarrantyClaimModal extends StatefulWidget {
  const WarrantyClaimModal({
    super.key,
    required this.controller,
    required this.order,
  });

  final ProductOrderController controller;
  final ProductOrderModel order;

  @override
  State<WarrantyClaimModal> createState() => _WarrantyClaimModalState();
}

class _WarrantyClaimModalState extends State<WarrantyClaimModal> {
  final TextEditingController _reasonController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final reason = _reasonController.text.trim();
    if (reason.length < 5) {
      setState(() => _errorText = 'Keluhan garansi minimal 5 karakter.');
      return;
    }
    AppMotion.mediumHaptic();
    final afterSales = widget.controller.afterSalesController;
    if (afterSales != null && afterSales.hasRemoteSupport) {
      String? entitlementId;
      for (final w in afterSales.allWarranties) {
        if (w.orderId == widget.order.id) {
          entitlementId = w.id;
          break;
        }
      }
      final firstItem = widget.order.items.isNotEmpty
          ? widget.order.items.first
          : null;
      final created = await afterSales.submitDirectWarrantyCaseRemote(
        orderId: widget.order.id,
        isService: false,
        title: firstItem?.title ?? 'Produk ${widget.order.orderNumber}',
        partnerId: widget.order.merchantId,
        reasonCode: 'PRODUCT_DEFECT',
        description: reason,
        chosenSolution: ClaimSolutionType.replacement,
        entitlementId: entitlementId,
        orderItemId: firstItem?.orderItemId ?? firstItem?.productId,
        claimedQuantity: firstItem?.quantity ?? 1,
      );
      if (!mounted) return;
      if (created == null) {
        FloatingToast.show(
          context,
          message:
              afterSales.syncError ??
              'Klaim garansi tidak dapat diajukan untuk pesanan ini.',
          type: ToastType.error,
        );
        return;
      }
      FloatingToast.show(
        context,
        message: 'Klaim garansi ${created.caseNumber} berhasil diajukan.',
        type: ToastType.success,
      );
      Navigator.of(context).pop(true);
      return;
    }

    final updated = widget.controller.submitWarrantyClaim(
      widget.order.id,
      reason: reason,
    );
    if (!mounted) return;
    if (updated == null) {
      FloatingToast.show(
        context,
        message: 'Klaim garansi tidak dapat diajukan untuk pesanan ini.',
        type: ToastType.error,
      );
      return;
    }
    FloatingToast.show(
      context,
      message: 'Klaim garansi ${updated.warrantyClaimId} berhasil diajukan.',
      type: ToastType.success,
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.infoSubtle,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.info.withValues(alpha: 0.3)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(PhosphorIconsFill.shieldCheck, size: 22, color: colors.info),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Klaim garansi produk berlaku untuk kendala fungsi atau cacat pabrik setelah barang diterima.',
                  style: textTheme.caption.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ServioTextField(
          controller: _reasonController,
          label: 'Kendala Produk',
          hint: 'Jelaskan kendala produk (minimal 5 karakter)',
          maxLines: 3,
          errorText: _errorText,
          onChanged: (_) {
            if (_errorText != null) setState(() => _errorText = null);
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Ajukan Klaim Garansi',
          icon: PhosphorIconsRegular.shieldPlus,
          onPressed: _submit,
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioButton.outline(
          label: 'Lihat Pusat Garansi',
          icon: PhosphorIconsRegular.arrowSquareOut,
          onPressed: () {
            Navigator.of(context).pop(false);
            Navigator.of(context).pushNamed(RouteNames.warranties);
          },
        ),
      ],
    );
  }
}
