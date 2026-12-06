import 'package:flutter/material.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../features/service_orders/models/service_order_models.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';

/// Verbal In-Person Customer Consent Recording Modal (`WORK-03`).
class WorkerInPersonConsentSheet {
  const WorkerInPersonConsentSheet._();

  static Future<String?> show(
    BuildContext context, {
    required ServiceOrderModel order,
  }) {
    return ServioBottomSheet.show<String>(
      context,
      title: 'Catat Persetujuan di Lokasi',
      subtitle: '${order.orderNumber} · v${order.diagnosis?.version ?? 1}',
      child: _InPersonConsentBody(order: order),
    );
  }
}

class _InPersonConsentBody extends StatefulWidget {
  const _InPersonConsentBody({required this.order});

  final ServiceOrderModel order;

  @override
  State<_InPersonConsentBody> createState() => _InPersonConsentBodyState();
}

class _InPersonConsentBodyState extends State<_InPersonConsentBody> {
  final TextEditingController _notesController = TextEditingController();
  bool _workerDeclared = false;
  String? _error;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_workerDeclared) {
      setState(
        () => _error =
            'Centang pernyataan persetujuan lisan pelanggan sebelum melanjutkan.',
      );
      return;
    }
    Navigator.of(context).pop(_notesController.text.trim());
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
            color: colors.warningSubtle,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.warning),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pencatatan Persetujuan Tatap Muka',
                style: textTheme.h3.copyWith(color: colors.warning),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Order ${widget.order.orderNumber} · Total Nilai: ${CurrencyFormatter.formatIdr(widget.order.executionGrossTotal)}',
                style: AppTypography.tabularStyle(
                  textTheme.caption.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: _workerDeclared,
          onChanged: (v) => setState(() {
            _workerDeclared = v ?? false;
            _error = null;
          }),
          title: Text(
            'Saya menyatakan pelanggan di lokasi telah menyetujui rincian pekerjaan dan estimasi biaya.',
            style: textTheme.bodySecondary.copyWith(color: colors.textPrimary),
          ),
        ),
        ServioTextField(
          key: const Key('worker_consent_notes_field'),
          controller: _notesController,
          label: 'Catatan Tambahan (Opsional)',
          hint: 'Contoh: Pelanggan hadir langsung dan setuju pengerjaan hari ini.',
          maxLines: 2,
        ),
        if (_error != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(_error!, style: textTheme.caption.copyWith(color: colors.error)),
        ],
        const SizedBox(height: AppSpacing.md),
        ServioButton.workerHighContrast(
          label: 'Catat & Mulai Pengerjaan',
          workerTone: WorkerButtonTone.success,
          onPressed: _submit,
        ),
      ],
    );
  }
}

