import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';

/// Validated payload returned by [WorkerReportDelaySheet].
typedef WorkerTripDelayPayload = ({int delayMinutes, String reason});

/// Modal bottom sheet allowing a Worker to report trip delay (`5..240` min + reason).
class WorkerReportDelaySheet extends StatefulWidget {
  const WorkerReportDelaySheet({
    super.key,
    required this.orderNumber,
    this.initialDelayMinutes,
    this.initialReason,
  });

  final String orderNumber;
  final int? initialDelayMinutes;
  final String? initialReason;

  static const List<int> presetMinutes = <int>[15, 30, 45, 60];
  static const List<String> presetReasons = <String>[
    'Macet parah',
    'Hujan deras',
    'Kendala kendaraan',
    'Antrean tugas sebelumnya',
  ];

  static Future<WorkerTripDelayPayload?> show(
    BuildContext context, {
    required String orderNumber,
    int? initialDelayMinutes,
    String? initialReason,
  }) {
    return ServioBottomSheet.show<WorkerTripDelayPayload>(
      context,
      title: 'Laporkan Keterlambatan Perjalanan',
      subtitle: 'Order $orderNumber · Info akan dikirim ke Pelanggan & Mitra',
      child: WorkerReportDelaySheet(
        orderNumber: orderNumber,
        initialDelayMinutes: initialDelayMinutes,
        initialReason: initialReason,
      ),
    );
  }

  @override
  State<WorkerReportDelaySheet> createState() => _WorkerReportDelaySheetState();
}

class _WorkerReportDelaySheetState extends State<WorkerReportDelaySheet> {
  final TextEditingController _customMinutesController =
      TextEditingController();
  final TextEditingController _reasonController = TextEditingController();
  late int _selectedMinutes;
  String? _minutesError;
  String? _reasonError;

  @override
  void initState() {
    super.initState();
    final initialMin = widget.initialDelayMinutes;
    if (initialMin != null &&
        WorkerReportDelaySheet.presetMinutes.contains(initialMin)) {
      _selectedMinutes = initialMin;
    } else if (initialMin != null && initialMin >= 5 && initialMin <= 240) {
      _selectedMinutes = initialMin;
      _customMinutesController.text = '$initialMin';
    } else {
      _selectedMinutes = WorkerReportDelaySheet.presetMinutes.first;
    }
    if (widget.initialReason != null && widget.initialReason!.trim().isNotEmpty) {
      _reasonController.text = widget.initialReason!.trim();
    }
  }

  @override
  void dispose() {
    _customMinutesController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  void _selectPresetMinutes(int minutes) {
    setState(() {
      _selectedMinutes = minutes;
      _customMinutesController.clear();
      _minutesError = null;
    });
  }

  void _selectPresetReason(String reason) {
    setState(() {
      _reasonController.text = reason;
      _reasonError = null;
    });
  }

  void _submit() {
    final customText = _customMinutesController.text.trim();
    int resolvedMinutes = _selectedMinutes;
    String? minutesErr;
    if (customText.isNotEmpty) {
      final parsed = int.tryParse(customText);
      if (parsed == null || parsed < 5 || parsed > 240) {
        minutesErr = 'Durasi keterlambatan harus antara 5 hingga 240 menit.';
      } else {
        resolvedMinutes = parsed;
      }
    }

    final trimmedReason = _reasonController.text.trim();
    String? reasonErr;
    if (trimmedReason.length < 3) {
      reasonErr = 'Alasan keterlambatan wajib diisi minimal 3 karakter.';
    } else if (trimmedReason.length > 500) {
      reasonErr = 'Alasan keterlambatan maksimal 500 karakter.';
    }

    if (minutesErr != null || reasonErr != null) {
      AppMotion.lightHaptic();
      setState(() {
        _minutesError = minutesErr;
        _reasonError = reasonErr;
      });
      FloatingToast.show(
        context,
        message: minutesErr ?? reasonErr!,
        type: ToastType.error,
      );
      return;
    }

    AppMotion.mediumHaptic();
    Navigator.of(context).pop((
      delayMinutes: resolvedMinutes,
      reason: trimmedReason,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final customText = _customMinutesController.text.trim();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.warningSubtle,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.warning.withValues(alpha: 0.4)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                PhosphorIconsFill.clockCountdown,
                size: 18,
                color: colors.warning,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Estimasi keterlambatan akan diperbarui pada radar pelanggan dan timeline pesanan secara transparan.',
                  style: textTheme.caption.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Perkiraan Tambahan Waktu *',
          style: textTheme.bodySecondary.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final minutes in WorkerReportDelaySheet.presetMinutes)
              InkWell(
                key: Key('worker_delay_chip_$minutes'),
                onTap: () => _selectPresetMinutes(minutes),
                borderRadius: AppRadius.pillAll,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: customText.isEmpty && _selectedMinutes == minutes
                          ? colors.primary
                          : colors.surfaceSoft,
                      borderRadius: AppRadius.pillAll,
                      border: Border.all(
                        color: customText.isEmpty && _selectedMinutes == minutes
                            ? colors.primary
                            : colors.border,
                      ),
                    ),
                    child: Text(
                      '+$minutes Menit',
                      style: textTheme.caption.copyWith(
                        color: customText.isEmpty && _selectedMinutes == minutes
                            ? ServioColorTokens.onPrimary
                            : colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioTextField(
          key: const Key('worker_delay_custom_minutes_field'),
          controller: _customMinutesController,
          label: 'Atau Durasi Kustom (5–240 Menit)',
          hint: 'Contoh: 20',
          keyboardType: TextInputType.number,
          errorText: _minutesError,
          onChanged: (_) {
            if (_minutesError != null) setState(() => _minutesError = null);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Alasan Keterlambatan *',
          style: textTheme.bodySecondary.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final preset in WorkerReportDelaySheet.presetReasons)
              ChoiceChip(
                label: Text(preset),
                selected: _reasonController.text.trim() == preset,
                onSelected: (_) => _selectPresetReason(preset),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioTextField(
          key: const Key('worker_delay_reason_field'),
          controller: _reasonController,
          label: 'Detail Alasan (Min. 3 karakter)',
          hint: 'Jelaskan kendala perjalanan secara singkat...',
          maxLines: 3,
          errorText: _reasonError,
          onChanged: (_) {
            if (_reasonError != null) setState(() => _reasonError = null);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: ServioButton.outline(
                label: 'Batal',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 2,
              child: ServioButton.workerHighContrast(
                key: const Key('worker_delay_submit_btn'),
                label: 'Kirim Info Keterlambatan',
                icon: PhosphorIconsBold.clockCountdown,
                workerTone: WorkerButtonTone.warning,
                onPressed: _submit,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
