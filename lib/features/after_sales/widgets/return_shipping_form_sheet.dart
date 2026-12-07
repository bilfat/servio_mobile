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

/// 6-field modal sheet to submit courier name, optional tracking number (for drop-off/Kurir Toko),
/// claimed return shipping fee, receipt photo ref, fee proof ref, and customer notes (`CUST-24`).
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
  final TextEditingController _receiptRefController = TextEditingController();
  final TextEditingController _feeProofRefController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  String? _courierError;

  @override
  void dispose() {
    _courierController.dispose();
    _trackingController.dispose();
    _feeController.dispose();
    _receiptRefController.dispose();
    _feeProofRefController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final courier = _courierController.text.trim();
    setState(() {
      _courierError = courier.isEmpty ? 'Nama kurir wajib diisi' : null;
    });
    if (_courierError != null) return;

    final fee = int.tryParse(_feeController.text.trim()) ?? 0;
    final updated = widget.controller.hasRemoteSupport
        ? await widget.controller.submitReturnShippingRemote(
            widget.claimCase.id,
            courierName: courier,
            trackingNumber: _trackingController.text.trim(),
            claimedFee: fee,
            shippingReceiptRef: _receiptRefController.text,
            feeProofRef: _feeProofRefController.text,
            customerNotes: _notesController.text,
          )
        : widget.controller.submitReturnShipping(
            widget.claimCase.id,
            courierName: courier,
            trackingNumber: _trackingController.text.trim(),
            claimedFee: fee,
            shippingReceiptRef: _receiptRefController.text,
            feeProofRef: _feeProofRefController.text,
            customerNotes: _notesController.text,
          );
    if (!mounted || updated == null) return;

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
          label: '1. Nama Ekspedisi / Kurir *',
          hint: 'Contoh: JNE Reguler, SiCepat, Kurir Toko',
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
          label: '2. Nomor Resi / AWB (Opsional)',
          hint: 'Kosongkan jika antar langsung / Kurir Toko',
          helperText: 'Opsional untuk pengantaran langsung ke toko/gudang.',
          prefixIcon: PhosphorIconsRegular.barcode,
        ),
        const SizedBox(height: AppSpacing.md),
        ServioTextField(
          key: const Key('return_shipping_fee_field'),
          controller: _feeController,
          label: '3. Klaim Ongkir Retur (Rp)',
          hint: 'Contoh: 12000',
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          prefixIcon: PhosphorIconsRegular.receipt,
        ),
        const SizedBox(height: AppSpacing.md),
        ServioTextField(
          key: const Key('return_shipping_receipt_ref_field'),
          controller: _receiptRefController,
          label: '4. Referensi / Foto Resi Pengiriman',
          hint: 'Contoh: foto_resi_jne.jpg atau tautan resi',
          prefixIcon: PhosphorIconsRegular.image,
        ),
        const SizedBox(height: AppSpacing.md),
        ServioTextField(
          key: const Key('return_shipping_fee_proof_field'),
          controller: _feeProofRefController,
          label: '5. Bukti Pembayaran Ongkir (Opsional)',
          hint: 'Contoh: struk_ongkir_12000.jpg',
          prefixIcon: PhosphorIconsRegular.fileText,
        ),
        const SizedBox(height: AppSpacing.md),
        ServioTextField(
          key: const Key('return_shipping_notes_field'),
          controller: _notesController,
          label: '6. Catatan Pengiriman Pelanggan',
          hint: 'Contoh: Paket dilapisi bubble wrap 3 lapis',
          maxLines: 2,
          prefixIcon: PhosphorIconsRegular.notePencil,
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
