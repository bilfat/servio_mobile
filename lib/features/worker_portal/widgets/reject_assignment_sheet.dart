import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/worker_portal_models.dart';

/// Mandatory 5-preset radio assignment rejection bottom sheet (`WORK-02` / `WORK-03`).
class RejectAssignmentSheet {
  const RejectAssignmentSheet._();

  static Future<String?> show(
    BuildContext context, {
    required String orderNumber,
    String? serviceTitle,
    String? responseDeadlineLabel,
    String? assignedAtLabel,
  }) {
    final cleanTitle = serviceTitle?.trim();
    final subtitle = (cleanTitle != null && cleanTitle.isNotEmpty)
        ? '$orderNumber · $cleanTitle'
        : '$orderNumber · Pilih alasan penolakan sebelum batas SLA berakhir';

    return ServioBottomSheet.show<String>(
      context,
      title: 'Tolak Penugasan Pekerjaan',
      subtitle: subtitle,
      child: _RejectAssignmentForm(
        responseDeadlineLabel: responseDeadlineLabel,
        assignedAtLabel: assignedAtLabel,
      ),
    );
  }
}

class _RejectAssignmentForm extends StatefulWidget {
  const _RejectAssignmentForm({
    this.responseDeadlineLabel,
    this.assignedAtLabel,
  });

  final String? responseDeadlineLabel;
  final String? assignedAtLabel;

  @override
  State<_RejectAssignmentForm> createState() => _RejectAssignmentFormState();
}

class _RejectAssignmentFormState extends State<_RejectAssignmentForm> {
  final TextEditingController _notesController = TextEditingController();
  String _selectedReason = WorkerFormPresets.rejectReasons.first;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    final notes = _notesController.text.trim();
    final combined = notes.isEmpty
        ? _selectedReason
        : '$_selectedReason: $notes';
    Navigator.of(context).pop(combined);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final deadline = widget.responseDeadlineLabel?.trim();
    final assignedAt = widget.assignedAtLabel?.trim();
    final hasSlaInfo =
        (deadline != null && deadline.isNotEmpty) ||
        (assignedAt != null && assignedAt.isNotEmpty);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasSlaInfo) ...[
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              if (deadline != null && deadline.isNotEmpty)
                StatusBadge(
                  label: 'Batas Respon SLA: $deadline',
                  icon: PhosphorIconsRegular.clockCountdown,
                  tone: StatusBadgeTone.warning,
                  compact: true,
                ),
              if (assignedAt != null && assignedAt.isNotEmpty)
                StatusBadge(
                  label: 'Ditugaskan: $assignedAt',
                  icon: PhosphorIconsRegular.calendarCheck,
                  tone: StatusBadgeTone.neutral,
                  compact: true,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.warningSubtle,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.warning.withValues(alpha: 0.45)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                PhosphorIconsFill.warningCircle,
                size: 18,
                color: colors.warning,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Perhatian Teknisi: Penolakan tugas akan mengembalikan pesanan ke antrean Provider untuk penugasan ulang ke teknisi lain. Pelanggan tidak perlu melakukan pemesanan ulang.',
                  style: textTheme.caption.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Pilih Alasan Penolakan *',
          style: textTheme.caption.copyWith(
            color: colors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        RadioGroup<String>(
          groupValue: _selectedReason,
          onChanged: _isSubmitting
              ? (_) {}
              : (value) {
                  if (value != null) setState(() => _selectedReason = value);
                },
          child: Column(
            children: [
              for (final reason in WorkerFormPresets.rejectReasons)
                RadioListTile<String>(
                  contentPadding: EdgeInsets.zero,
                  value: reason,
                  title: Text(
                    reason,
                    style: textTheme.bodySecondary.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioTextField(
          key: const Key('worker_reject_notes_field'),
          controller: _notesController,
          enabled: !_isSubmitting,
          label: 'Catatan Tambahan (Opsional)',
          hint: 'Tambahkan detail kendala operasional untuk pihak Provider...',
          maxLines: 2,
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            ServioButton.outline(
              key: const Key('worker_reject_cancel_btn'),
              label: 'Kembali',
              isExpanded: false,
              onPressed: _isSubmitting
                  ? null
                  : () => Navigator.of(context).pop(),
            ),
            ServioButton.workerHighContrast(
              key: const Key('worker_reject_confirm_btn'),
              label: 'Konfirmasi Tolak Tugas',
              icon: PhosphorIconsBold.xCircle,
              workerTone: WorkerButtonTone.warning,
              isExpanded: false,
              isLoading: _isSubmitting,
              onPressed: _isSubmitting ? null : _submit,
            ),
          ],
        ),
      ],
    );
  }
}
