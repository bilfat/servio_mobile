import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../after_sales/controllers/after_sales_controller.dart';
import '../../after_sales/models/after_sales_enums.dart';
import '../controllers/service_order_controller.dart';
import '../models/service_order_models.dart';

/// Opens the 1–5 star service rating & review modal (`OrderReviewModal`).
Future<bool?> showOrderReviewSheet(
  BuildContext context, {
  required ServiceOrderController controller,
  required String orderId,
}) {
  return ServioBottomSheet.show<bool>(
    context,
    title: 'Beri Ulasan Layanan',
    subtitle: 'Bagikan pengalaman Anda bersama teknisi mitra',
    child: OrderReviewSheet(controller: controller, orderId: orderId),
  );
}

/// Opens the quick warranty claim modal linked to a completed service order.
Future<bool?> showWarrantyClaimQuickSheet(
  BuildContext context, {
  required ServiceOrderModel order,
  AfterSalesController? afterSalesController,
}) {
  return ServioBottomSheet.show<bool>(
    context,
    title: 'Klaim Garansi Layanan',
    subtitle: '${order.orderNumber} · Garansi ${order.warrantyDays} Hari',
    child: WarrantyClaimQuickSheet(
      order: order,
      afterSalesController: afterSalesController,
    ),
  );
}

/// Interactive 1–5 star rating and review submission sheet.
class OrderReviewSheet extends StatefulWidget {
  const OrderReviewSheet({
    super.key,
    required this.controller,
    required this.orderId,
  });

  final ServiceOrderController controller;
  final String orderId;

  @override
  State<OrderReviewSheet> createState() => _OrderReviewSheetState();
}

class _OrderReviewSheetState extends State<OrderReviewSheet> {
  final TextEditingController _commentController = TextEditingController();
  int _rating = 5;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  String get _ratingLabel => switch (_rating) {
    1 => 'Sangat Kurang',
    2 => 'Kurang Memuaskan',
    3 => 'Cukup Baik',
    4 => 'Memuaskan',
    _ => 'Sangat Puas',
  };

  void _submit() {
    AppMotion.mediumHaptic();
    final updated = widget.controller.submitOrderReview(
      widget.orderId,
      rating: _rating,
      review: _commentController.text,
    );
    if (!mounted) return;
    if (updated == null) {
      FloatingToast.show(
        context,
        message: 'Ulasan hanya dapat dikirim untuk pesanan yang selesai.',
        type: ToastType.error,
      );
      return;
    }
    FloatingToast.show(
      context,
      message: 'Terima kasih! Ulasan $_rating★ berhasil dikirim.',
      type: ToastType.success,
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final order = widget.controller.findOrderById(widget.orderId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (order != null)
          Text(
            '${order.serviceTitle} · ${order.workerName ?? order.providerName}',
            style: textTheme.bodySecondary.copyWith(color: colors.textSecondary),
          ),
        const SizedBox(height: AppSpacing.md),
        Center(
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.xs,
            children: [
              for (var star = 1; star <= 5; star++)
                IconButton(
                  onPressed: () {
                    AppMotion.selectionHaptic();
                    setState(() => _rating = star);
                  },
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  tooltip: 'Bintang $star',
                  icon: Icon(
                    star <= _rating
                        ? PhosphorIconsFill.star
                        : PhosphorIconsRegular.star,
                    size: 28,
                    color: star <= _rating ? colors.warning : colors.border,
                  ),
                ),
            ],
          ),
        ),
        Center(
          child: Text(
            '$_rating/5 · $_ratingLabel',
            style: textTheme.caption.copyWith(
              color: colors.primaryBright,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ServioTextField(
          controller: _commentController,
          label: 'Ulasan Anda (Opsional)',
          hint: 'Ceritakan ketepatan waktu, kerapian kerja, & hasil perbaikan',
          maxLines: 3,
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Kirim Ulasan',
          icon: PhosphorIconsRegular.paperPlaneTilt,
          onPressed: _submit,
        ),
      ],
    );
  }
}

/// Quick warranty claim modal for completed orders with direct route to Warranty Center.
class WarrantyClaimQuickSheet extends StatefulWidget {
  const WarrantyClaimQuickSheet({
    super.key,
    required this.order,
    this.afterSalesController,
  });

  final ServiceOrderModel order;
  final AfterSalesController? afterSalesController;

  @override
  State<WarrantyClaimQuickSheet> createState() =>
      _WarrantyClaimQuickSheetState();
}

class _WarrantyClaimQuickSheetState extends State<WarrantyClaimQuickSheet> {
  final TextEditingController _issueController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _issueController.dispose();
    super.dispose();
  }

  void _submitClaim() {
    final issue = _issueController.text.trim();
    if (issue.length < 5) {
      setState(() => _errorText = 'Keluhan garansi minimal 5 karakter.');
      return;
    }
    AppMotion.mediumHaptic();
    widget.afterSalesController?.registerOrderWarrantyClaim(
      claimId: 'wrm-srv-${widget.order.id}',
      orderId: widget.order.id,
      orderNumber: widget.order.orderNumber,
      itemTitle: widget.order.serviceTitle,
      partnerId: widget.order.providerId,
      partnerName: widget.order.providerName,
      category: AfterSalesCategory.service,
      reason: issue,
      claimAmountIdr: widget.order.grandTotal,
      technicianName: widget.order.workerName,
      claimedQuantity: 1,
    );
    FloatingToast.show(
      context,
      message:
          'Klaim garansi untuk ${widget.order.orderNumber} berhasil diajukan.',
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
              Icon(
                PhosphorIconsFill.shieldCheck,
                size: 22,
                color: colors.info,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  'Garansi Digital ${widget.order.warrantyDays} Hari aktif untuk ${widget.order.serviceTitle}.',
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ServioTextField(
          controller: _issueController,
          label: 'Kendala yang Dialami Kembali',
          hint: 'Jelaskan kendala pasca perbaikan (minimal 5 karakter)',
          errorText: _errorText,
          maxLines: 3,
          onChanged: (_) {
            if (_errorText != null) {
              setState(() => _errorText = null);
            }
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Ajukan Klaim Garansi',
          icon: PhosphorIconsRegular.shieldPlus,
          onPressed: _submitClaim,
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
