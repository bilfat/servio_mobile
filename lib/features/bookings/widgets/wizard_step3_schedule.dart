import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../models/booking_wizard_state.dart';
import 'wizard_step3_controls.dart';

/// Step 3 of Booking Wizard: `SEKARANG` vs `NANTI` toggle, Date Picker, 24h pickers, & 12 quick slots (`CUST-11`).
class WizardStep3Schedule extends StatelessWidget {
  const WizardStep3Schedule({
    super.key,
    required this.state,
    required this.onModeChanged,
    required this.onDateChanged,
    required this.onHourChanged,
    required this.onMinuteChanged,
    required this.onQuickTimeSelected,
  });

  final BookingWizardState state;
  final ValueChanged<String> onModeChanged;
  final ValueChanged<DateTime> onDateChanged;
  final ValueChanged<String> onHourChanged;
  final ValueChanged<String> onMinuteChanged;
  final ValueChanged<String> onQuickTimeSelected;

  static final List<String> _hours24 = List<String>.generate(
    24,
    (index) => index.toString().padLeft(2, '0'),
  );

  static final List<String> _minutes60 = List<String>.generate(
    60,
    (index) => index.toString().padLeft(2, '0'),
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final isScheduledLater = state.scheduleMode == 'NANTI';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Pilih Waktu Kunjungan *',
          style: textTheme.h3.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Tentukan apakah teknisi perlu datang secepatnya atau sesuai jadwal pilihan Anda.',
          style: textTheme.bodySecondary.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        WizardScheduleModeCard(
          cardKey: const ValueKey('wizard_mode_sekarang'),
          icon: PhosphorIconsFill.lightning,
          title: 'SEKARANG (Butuh Cepat)',
          subtitle: 'Teknisi terdekat langsung ditugaskan hari ini.',
          selected: state.scheduleMode == 'SEKARANG',
          onTap: () => onModeChanged('SEKARANG'),
        ),
        const SizedBox(height: AppSpacing.sm),
        WizardScheduleModeCard(
          cardKey: const ValueKey('wizard_mode_nanti'),
          icon: PhosphorIconsFill.calendarCheck,
          title: 'NANTI (Pilih Tanggal & Jam)',
          subtitle: 'Atur tanggal dan slot waktu kunjungan 24 jam.',
          selected: isScheduledLater,
          onTap: () => onModeChanged('NANTI'),
        ),
        if (isScheduledLater) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Tanggal Kunjungan (7 Pilihan Cepat)',
            style: textTheme.bodySecondary.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: List<Widget>.generate(7, (offset) {
              final now = DateTime.now();
              final date = DateTime(now.year, now.month, now.day)
                  .add(Duration(days: offset));
              final selected =
                  state.scheduledDate.year == date.year &&
                  state.scheduledDate.month == date.month &&
                  state.scheduledDate.day == date.day;
              final pillLabel = switch (offset) {
                0 => 'Hari Ini',
                1 => 'Besok',
                2 => 'Lusa',
                _ => '${date.day} ${BookingWizardState.monthNamesId[date.month - 1].substring(0, 3)}',
              };
              return ChoiceChip(
                key: ValueKey('wizard_quick_date_$offset'),
                label: Text(pillLabel),
                selected: selected,
                onSelected: (_) => onDateChanged(date),
                selectedColor: colors.sky,
                backgroundColor: colors.surfaceSoft,
                labelStyle: textTheme.caption.copyWith(
                  color: selected ? colors.primaryBright : colors.textPrimary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
                side: BorderSide(
                  color: selected ? colors.primaryBright : colors.border,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadius.pillAll,
                ),
              );
            }),
          ),
          const SizedBox(height: AppSpacing.sm),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: InkWell(
              key: const ValueKey('wizard_date_picker_btn'),
              onTap: () => _pickDate(context),
              borderRadius: AppRadius.inputAll,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceCard,
                  borderRadius: AppRadius.inputAll,
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  children: [
                    Icon(
                      PhosphorIconsRegular.calendarBlank,
                      size: 20,
                      color: colors.primaryBright,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        _formatFullDate(state.scheduledDate),
                        style: AppTypography.tabularStyle(
                          textTheme.bodyPrimary.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      'Ubah',
                      style: textTheme.caption.copyWith(
                        color: colors.primaryBright,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Jam Kunjungan (Format 24 Jam)',
            style: textTheme.bodySecondary.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs + 2),
          Row(
            children: [
              Expanded(
                child: WizardTimeUnitDropdown(
                  dropdownKey: const ValueKey('wizard_hour_dropdown'),
                  label: 'Jam (00-23)',
                  value: state.customHour,
                  options: _hours24,
                  onChanged: onHourChanged,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: WizardTimeUnitDropdown(
                  dropdownKey: const ValueKey('wizard_minute_dropdown'),
                  label: 'Menit (00-59)',
                  value: state.customMinute,
                  options: _minutes60,
                  onChanged: onMinuteChanged,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Waktu Populer (12 Pilihan Cepat)',
            style: textTheme.bodySecondary.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: BookingWizardState.popularTimes
                .map((slot) {
                  final selected =
                      '${state.customHour}:${state.customMinute}' == slot;
                  return WizardTimeSlotChip(
                    chipKey: ValueKey('wizard_slot_$slot'),
                    label: slot,
                    selected: selected,
                    onTap: () => onQuickTimeSelected(slot),
                  );
                })
                .toList(growable: false),
          ),
        ],
      ],
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initial = state.scheduledDate.isBefore(today)
        ? today
        : state.scheduledDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: today.add(const Duration(days: 90)),
    );
    if (picked != null) {
      onDateChanged(DateTime(picked.year, picked.month, picked.day));
    }
  }

  String _formatFullDate(DateTime date) {
    final month = BookingWizardState.monthNamesId[date.month - 1];
    return '${date.day} $month ${date.year}';
  }
}
