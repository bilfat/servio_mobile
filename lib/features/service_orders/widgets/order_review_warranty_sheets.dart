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
import '../models/service_order_models.dart';

export 'service_order_review_sheet.dart';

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

  Future<void> _submitClaim() async {
    final issue = _issueController.text.trim();
    if (issue.length < 5) {
      setState(() => _errorText = 'Keluhan garansi minimal 5 karakter.');
      return;
    }
    AppMotion.mediumHaptic();
    final afterSales = widget.afterSalesController;
    if (afterSales != null && afterSales.hasRemoteSupport) {
      String? entitlementId;
      for (final w in afterSales.allWarranties) {
        if (w.orderId == widget.order.id) {
          entitlementId = w.id;
          break;
        }
      }
      final created = await afterSales.submitDirectWarrantyCaseRemote(
        orderId: widget.order.id,
        isService: true,
        title: widget.order.serviceTitle,
        partnerId: widget.order.providerId,
        reasonCode: 'SERVICE_ISSUE',
        description: issue,
        chosenSolution: ClaimSolutionType.rework,
        entitlementId: entitlementId,
        claimedQuantity: 1,
      );
      if (!mounted) return;
      if (created == null) {
        setState(
          () => _errorText =
              afterSales.syncError ?? 'Gagal mengajukan klaim garansi layanan.',
        );
        return;
      }
      FloatingToast.show(
        context,
        message:
            'Klaim garansi untuk ${widget.order.orderNumber} berhasil diajukan.',
        type: ToastType.success,
      );
      Navigator.of(context).pop(true);
      return;
    }

    afterSales?.registerOrderWarrantyClaim(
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
