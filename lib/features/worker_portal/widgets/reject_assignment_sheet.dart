import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../models/worker_portal_models.dart';

/// Mandatory 5-preset radio assignment rejection bottom sheet (`WORK-02` / `WORK-03`).
class RejectAssignmentSheet {
  const RejectAssignmentSheet._();

  static Future<String?> show(
    BuildContext context, {
    required String orderNumber,
  }) {
    return ServioBottomSheet.show<String>(
      context,
      title: 'Tolak Penugasan $orderNumber',
      subtitle: 'Pilih alasan penolakan sebelum batas SLA berakhir',
      child: const _RejectAssignmentForm(),
    );
  }
}

class _RejectAssignmentForm extends StatefulWidget {
  const _RejectAssignmentForm();

  @override
  State<_RejectAssignmentForm> createState() => _RejectAssignmentFormState();
}

class _RejectAssignmentFormState extends State<_RejectAssignmentForm> {
  final TextEditingController _notesController = TextEditingController();
  String _selectedReason = WorkerFormPresets.rejectReasons.first;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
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

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RadioGroup<String>(
          groupValue: _selectedReason,
          onChanged: (value) {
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
          label: 'Catatan Tambahan (Opsional)',
          hint: 'Contoh: Masih mengerjakan order darurat lain di area berbeda.',
          maxLines: 2,
        ),
        const SizedBox(height: AppSpacing.md),
        ServioButton.workerHighContrast(
          label: 'Konfirmasi Tolak Tugas',
          workerTone: WorkerButtonTone.warning,
          onPressed: _submit,
        ),
      ],
    );
  }
}
