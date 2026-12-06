import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../models/worker_portal_models.dart';

typedef WorkerIssueReportPayload = ({String issueKind, String description});

/// Field / Payment Issue Reporting Modal (`WORK-03`).
class WorkerReportIssueSheet {
  const WorkerReportIssueSheet._();

  static Future<WorkerIssueReportPayload?> show(
    BuildContext context, {
    required String orderNumber,
  }) {
    return ServioBottomSheet.show<WorkerIssueReportPayload>(
      context,
      title: 'Laporkan Kendala $orderNumber',
      subtitle: 'Catatan kendala diteruskan resmi ke Bengkel & Admin Servio',
      child: const _ReportIssueFormBody(),
    );
  }
}

class _ReportIssueFormBody extends StatefulWidget {
  const _ReportIssueFormBody();

  @override
  State<_ReportIssueFormBody> createState() => _ReportIssueFormBodyState();
}

class _ReportIssueFormBodyState extends State<_ReportIssueFormBody> {
  final TextEditingController _descriptionController = TextEditingController();
  String _selectedKind = WorkerFormPresets.issueKinds.first;
  String? _error;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _descriptionController.text.trim();
    if (trimmed.length < 5) {
      setState(
        () => _error = 'Deskripsi kendala wajib diisi minimal 5 karakter.',
      );
      return;
    }
    Navigator.of(context).pop((issueKind: _selectedKind, description: trimmed));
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
          groupValue: _selectedKind,
          onChanged: (value) {
            if (value != null) setState(() => _selectedKind = value);
          },
          child: Column(
            children: [
              for (final kind in WorkerFormPresets.issueKinds)
                RadioListTile<String>(
                  contentPadding: EdgeInsets.zero,
                  value: kind,
                  title: Text(
                    kind,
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
          key: const Key('worker_issue_description_field'),
          controller: _descriptionController,
          label: 'Detail Kronologi Kendala (Min. 5 karakter) *',
          hint: 'Jelaskan kendala pembayaran atau kondisi lapangan secara singkat',
          errorText: _error,
          maxLines: 3,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        ServioButton.workerHighContrast(
          label: 'Kirim Laporan Kendala',
          workerTone: WorkerButtonTone.warning,
          onPressed: _submit,
        ),
      ],
    );
  }
}

