import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../models/service_order_models.dart';

/// Itemized quotation breakdown card (`laborCost`, `materialCost`, `surveyFee`, `surveyFeeDeduction`, `finalPayableAmount`).
class QuotationBreakdownCard extends StatelessWidget {
  const QuotationBreakdownCard({super.key, required this.quotation});

  final QuotationModel quotation;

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
          Text(
            'Rincian Tenaga, Material & Survei',
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final item in quotation.items) ...[
            _LineItemRow(item: item),
            const SizedBox(height: AppSpacing.sm),
          ],
          Divider(height: AppSpacing.lg, color: colors.border),
          _AmountRow(
            label: 'Subtotal Tenaga Kerja',
            value: CurrencyFormatter.formatIdr(quotation.laborCost),
          ),
          _AmountRow(
            label: 'Subtotal Material & Sparepart',
            value: CurrencyFormatter.formatIdr(quotation.materialCost),
          ),
          _AmountRow(
            label: 'Biaya Survei Awal',
            value: CurrencyFormatter.formatIdr(quotation.surveyFee),
          ),
          if (quotation.surveyFeeDeduction > 0)
            _AmountRow(
              label: 'Potongan Biaya Survei',
              value:
                  '-${CurrencyFormatter.formatIdr(quotation.surveyFeeDeduction)}',
              valueColor: colors.success,
            ),
          Divider(height: AppSpacing.lg, color: colors.border),
          _AmountRow(
            label: 'Total Akhir Dibayar',
            value: CurrencyFormatter.formatIdr(quotation.finalPayableAmount),
            valueColor: colors.primaryBright,
            isBold: true,
          ),
        ],
      ),
    );
  }
}

class _LineItemRow extends StatelessWidget {
  const _LineItemRow({required this.item});

  final QuotationLineItem item;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.label,
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${item.category} · ${item.quantity}x',
                style: textTheme.caption.copyWith(color: colors.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          CurrencyFormatter.formatIdr(item.total),
          style: AppTypography.tabularStyle(
            textTheme.bodySecondary.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.isBold = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: (isBold ? textTheme.bodyPrimary : textTheme.bodySecondary)
                  .copyWith(
                    color: isBold ? colors.textPrimary : colors.textSecondary,
                    fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
                  ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTypography.tabularStyle(
                (isBold ? textTheme.h3 : textTheme.bodySecondary).copyWith(
                  color: valueColor ?? colors.textPrimary,
                  fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet form validating `negoNote >= 5` characters.
class NegotiationNoteSheet extends StatefulWidget {
  const NegotiationNoteSheet({super.key});

  @override
  State<NegotiationNoteSheet> createState() => _NegotiationNoteSheetState();
}

class _NegotiationNoteSheetState extends State<NegotiationNoteSheet> {
  final TextEditingController _noteController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _noteController.text.trim();
    if (trimmed.length < 5) {
      setState(() => _errorText = 'Catatan negosiasi minimal 5 karakter.');
      return;
    }
    Navigator.of(context).pop(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ServioTextField(
          controller: _noteController,
          label: 'Catatan Negosiasi / Alasan Penolakan',
          hint: 'Contoh: Mohon sesuaikan biaya jasa atau opsi sparepart lain.',
          maxLines: 3,
          errorText: _errorText,
          onChanged: (_) {
            if (_errorText != null) {
              setState(() => _errorText = null);
            }
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Kirim Negosiasi',
          icon: PhosphorIconsRegular.paperPlaneTilt,
          onPressed: _submit,
        ),
      ],
    );
  }
}

/// Bottom sheet form validating quotation rejection reason (`>= 5` chars).
class RejectQuotationSheet extends StatefulWidget {
  const RejectQuotationSheet({super.key});

  @override
  State<RejectQuotationSheet> createState() => _RejectQuotationSheetState();
}

class _RejectQuotationSheetState extends State<RejectQuotationSheet> {
  final TextEditingController _reasonController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _reasonController.text.trim();
    if (trimmed.length < 5) {
      setState(() => _errorText = 'Alasan penolakan minimal 5 karakter.');
      return;
    }
    Navigator.of(context).pop(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.errorSubtle,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.error.withValues(alpha: 0.3)),
          ),
          child: Text(
            'Menolak kuotasi akan menghentikan proses perbaikan dan menutup penawaran harga ini.',
            style: textTheme.caption.copyWith(color: colors.textPrimary),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ServioTextField(
          controller: _reasonController,
          label: 'Alasan Penolakan Kuotasi',
          hint: 'Contoh: Biaya melebihi anggaran atau ingin mencari opsi lain.',
          maxLines: 3,
          errorText: _errorText,
          onChanged: (_) {
            if (_errorText != null) {
              setState(() => _errorText = null);
            }
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.secondary(
          label: 'Konfirmasi Tolak Kuotasi',
          icon: PhosphorIconsRegular.xCircle,
          onPressed: _submit,
        ),
      ],
    );
  }
}
