import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/mock/mock_after_sales.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../controllers/after_sales_controller.dart';
import '../models/after_sales_models.dart';

/// Modal sheet for filing a warranty claim (`CUST-24`): qty, reason, min 10-char note, solution & max 4 photos.
class WarrantyClaimSheet extends StatefulWidget {
  const WarrantyClaimSheet({
    super.key,
    required this.controller,
    required this.warranty,
  });

  final AfterSalesController controller;
  final WarrantyCardModel warranty;

  static Future<WarrantyClaimCaseModel?> show(
    BuildContext context, {
    required AfterSalesController controller,
    required WarrantyCardModel warranty,
  }) {
    return ServioBottomSheet.show<WarrantyClaimCaseModel>(
      context,
      title: 'Ajukan Klaim Garansi',
      subtitle: '${warranty.orderNumber} · ${warranty.partnerName}',
      child: WarrantyClaimSheet(controller: controller, warranty: warranty),
    );
  }

  @override
  State<WarrantyClaimSheet> createState() => _WarrantyClaimSheetState();
}

class _WarrantyClaimSheetState extends State<WarrantyClaimSheet> {
  final TextEditingController _descController = TextEditingController();
  late String _selectedReason;
  late ClaimSolutionType _selectedSolution;
  int _claimedQty = 1;
  final List<String> _evidencePhotos = <String>['foto_sampel_kendala.jpg'];
  String? _descError;

  List<String> get _reasons =>
      widget.warranty.category == AfterSalesCategory.service
      ? MockAfterSales.serviceClaimReasons
      : MockAfterSales.productClaimReasons;

  @override
  void initState() {
    super.initState();
    _selectedReason = _reasons.first;
    _selectedSolution = widget.warranty.category == AfterSalesCategory.service
        ? ClaimSolutionType.rework
        : ClaimSolutionType.replacement;
  }

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  void _addPhoto() {
    if (_evidencePhotos.length >= 4) return;
    setState(() {
      _evidencePhotos.add('bukti_garansi_${_evidencePhotos.length + 1}.jpg');
    });
  }

  void _submit() {
    final desc = _descController.text.trim();
    if (desc.length < 10) {
      setState(() => _descError = 'Deskripsi kendala minimal 10 karakter');
      return;
    }

    final created = widget.controller.submitWarrantyClaim(
      warrantyId: widget.warranty.id,
      claimedQuantity: _claimedQty,
      selectedReason: _selectedReason,
      description: desc,
      chosenSolution: _selectedSolution,
      evidencePhotos: _evidencePhotos,
    );
    if (created == null) {
      FloatingToast.show(
        context,
        message: 'Klaim garansi tidak dapat diajukan ulang untuk order ini.',
        type: ToastType.error,
      );
      return;
    }

    FloatingToast.show(
      context,
      message: 'Klaim ${created.caseNumber} berhasil diajukan.',
      type: ToastType.success,
    );
    Navigator.of(context).pop(created);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.warranty.quantity > 1) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  'Jumlah Unit Diklaim (Maks ${widget.warranty.quantity})',
                  style: textTheme.caption.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                onPressed: _claimedQty > 1
                    ? () => setState(() => _claimedQty--)
                    : null,
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                icon: const Icon(PhosphorIconsRegular.minusCircle),
              ),
              Text(
                '$_claimedQty',
                style: AppTypography.tabularStyle(
                  textTheme.h3.copyWith(color: colors.textPrimary),
                ),
              ),
              IconButton(
                onPressed: _claimedQty < widget.warranty.quantity
                    ? () => setState(() => _claimedQty++)
                    : null,
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                icon: const Icon(PhosphorIconsRegular.plusCircle),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Text(
          'Alasan Pengajuan Klaim',
          style: textTheme.caption.copyWith(
            color: colors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        DropdownButtonFormField<String>(
          initialValue: _selectedReason,
          isExpanded: true,
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderRadius: AppRadius.inputAll,
              borderSide: BorderSide(color: colors.border),
            ),
          ),
          items: [
            for (final reason in _reasons)
              DropdownMenuItem(value: reason, child: Text(reason)),
          ],
          onChanged: (val) {
            if (val != null) setState(() => _selectedReason = val);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Solusi yang Diharapkan',
          style: textTheme.caption.copyWith(
            color: colors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final sol in ClaimSolutionType.values)
              InkWell(
                onTap: () => setState(() => _selectedSolution = sol),
                borderRadius: AppRadius.pillAll,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: _selectedSolution == sol
                        ? colors.primary
                        : colors.surfaceSoft,
                    borderRadius: AppRadius.pillAll,
                    border: Border.all(
                      color: _selectedSolution == sol
                          ? colors.primary
                          : colors.border,
                    ),
                  ),
                  child: Text(
                    sol.labelId,
                    style: textTheme.caption.copyWith(
                      color: _selectedSolution == sol
                          ? ServioColorTokens.onPrimary
                          : colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        ServioTextField(
          key: const Key('warranty_claim_description_field'),
          controller: _descController,
          label: 'Deskripsi Kendala (Min. 10 Karakter)',
          hint: 'Jelaskan gejala kerusakan setelah servis atau saat barang dipakai...',
          errorText: _descError,
          maxLines: 3,
          onChanged: (_) {
            if (_descError != null) setState(() => _descError = null);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (var i = 0; i < _evidencePhotos.length; i++)
              Chip(
                label: Text(_evidencePhotos[i]),
                onDeleted: _evidencePhotos.length > 1
                    ? () => setState(() => _evidencePhotos.removeAt(i))
                    : null,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        ServioButton.outline(
          label: 'Tambah Foto Bukti (${_evidencePhotos.length}/4)',
          icon: PhosphorIconsRegular.camera,
          onPressed: _evidencePhotos.length < 4 ? _addPhoto : null,
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Kirim Pengajuan Klaim',
          icon: PhosphorIconsBold.paperPlaneRight,
          onPressed: _submit,
        ),
      ],
    );
  }
}
