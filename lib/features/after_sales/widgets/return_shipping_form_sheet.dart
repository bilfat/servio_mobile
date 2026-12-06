import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../controllers/after_sales_controller.dart';
import '../models/after_sales_models.dart';

/// Modal sheet to submit courier name, tracking code, and claimed return shipping fee (`CUST-24`).
class ReturnShippingFormSheet extends StatefulWidget {
  const ReturnShippingFormSheet({
    super.key,
    required this.controller,
    required this.claimCase,
  });

  final AfterSalesController controller;
  final WarrantyClaimCaseModel claimCase;

  static Future<WarrantyClaimCaseModel?> show(
    BuildContext context, {
    required AfterSalesController controller,
    required WarrantyClaimCaseModel claimCase,
  }) {
    return ServioBottomSheet.show<WarrantyClaimCaseModel>(
      context,
      title: 'Data & Resi Retur Fisik',
      subtitle: '${claimCase.caseNumber} · ${claimCase.itemTitle}',
      child: ReturnShippingFormSheet(
        controller: controller,
        claimCase: claimCase,
      ),
    );
  }

  @override
  State<ReturnShippingFormSheet> createState() =>
      _ReturnShippingFormSheetState();
}

class _ReturnShippingFormSheetState extends State<ReturnShippingFormSheet> {
  final TextEditingController _courierController = TextEditingController();
  final TextEditingController _trackingController = TextEditingController();
  final TextEditingController _feeController = TextEditingController();
  String? _courierError;
  String? _trackingError;

  @override
  void dispose() {
    _courierController.dispose();
    _trackingController.dispose();
    _feeController.dispose();
    super.dispose();
  }

  void _submit() {
    final courier = _courierController.text.trim();
    final tracking = _trackingController.text.trim();
    setState(() {
      _courierError = courier.isEmpty ? 'Nama kurir wajib diisi' : null;
      _trackingError = tracking.isEmpty ? 'Nomor resi wajib diisi' : null;
    });
    if (_courierError != null || _trackingError != null) return;

    final fee = int.tryParse(_feeController.text.trim()) ?? 0;
    final updated = widget.controller.submitReturnShipping(
      widget.claimCase.id,
      courierName: courier,
      trackingNumber: tracking,
      claimedFee: fee,
    );
    if (updated == null) return;

    FloatingToast.show(
      context,
      message: 'Resi pengiriman retur ${updated.returnTrackingNumber} disimpan.',
      type: ToastType.success,
    );
    Navigator.of(context).pop(updated);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ServioTextField(
          key: const Key('return_shipping_courier_field'),
          controller: _courierController,
          label: 'Nama Ekspedisi / Kurir',
          hint: 'Contoh: JNE Reguler, SiCepat, J&T',
          errorText: _courierError,
          prefixIcon: PhosphorIconsRegular.truck,
          onChanged: (_) {
            if (_courierError != null) setState(() => _courierError = null);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        ServioTextField(
          key: const Key('return_shipping_tracking_field'),
          controller: _trackingController,
          label: 'Nomor Resi Pengiriman',
          hint: 'Masukkan nomor resi resmi kurir',
          errorText: _trackingError,
          prefixIcon: PhosphorIconsRegular.barcode,
          onChanged: (_) {
            if (_trackingError != null) setState(() => _trackingError = null);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        ServioTextField(
          key: const Key('return_shipping_fee_field'),
          controller: _feeController,
          label: 'Klaim Ongkir Retur (Opsional, Rp)',
          hint: 'Contoh: 12000',
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          prefixIcon: PhosphorIconsRegular.receipt,
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Simpan Resi Retur',
          icon: PhosphorIconsBold.check,
          onPressed: _submit,
        ),
      ],
    );
  }
}
