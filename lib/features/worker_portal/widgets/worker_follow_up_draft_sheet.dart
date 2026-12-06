import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../service_orders/models/service_order_enums.dart';
import '../../service_orders/models/service_order_models.dart';

typedef WorkerFollowUpConfirmation = ({String dateLabel, String timeSlot});

/// Interactive Follow-Up Order Draft modal (`FollowUpOrderDraftModal`) for Worker.
class WorkerFollowUpDraftSheet extends StatefulWidget {
  const WorkerFollowUpDraftSheet({
    super.key,
    required this.order,
    required this.draft,
  });

  final ServiceOrderModel order;
  final WorkerFollowUpDraftModel draft;

  static Future<WorkerFollowUpConfirmation?> show(
    BuildContext context, {
    required ServiceOrderModel order,
    required WorkerFollowUpDraftModel draft,
  }) {
    return ServioBottomSheet.show<WorkerFollowUpConfirmation>(
      context,
      title: 'Lanjutkan Perbaikan — Draft Order Lanjutan',
      subtitle: 'Ref #${draft.originalOrderId} · ${draft.serviceTitle}',
      child: WorkerFollowUpDraftSheet(order: order, draft: draft),
    );
  }

  @override
  State<WorkerFollowUpDraftSheet> createState() =>
      _WorkerFollowUpDraftSheetState();
}

class _WorkerFollowUpDraftSheetState extends State<WorkerFollowUpDraftSheet> {
  static const List<String> _slots = <String>[
    '09:00 - 11:00 WIB',
    '11:00 - 13:00 WIB',
    '14:00 - 16:00 WIB',
    '16:00 - 18:00 WIB',
  ];

  late final List<DateTime> _dateOptions;
  int _selectedDateIndex = 1;
  String _selectedSlot = _slots.first;
  bool _confirmCondition = false;
  bool _confirmSparepartReady = false;
  bool _showValidation = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _dateOptions = List<DateTime>.generate(
      4,
      (i) => today.add(Duration(days: i)),
    );
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = date.difference(today).inDays;
    final label = '${date.day} ${months[date.month - 1]} ${date.year}';
    if (diff == 0) return 'Hari ini, $label';
    if (diff == 1) return 'Besok, $label';
    return label;
  }

  void _submit() {
    if (!_confirmCondition || !_confirmSparepartReady) {
      AppMotion.lightHaptic();
      setState(() => _showValidation = true);
      return;
    }
    AppMotion.mediumHaptic();
    Navigator.of(context).pop((
      dateLabel: _formatDate(_dateOptions[_selectedDateIndex]),
      timeSlot: _selectedSlot,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final draft = widget.draft;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.successSubtle,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.success.withValues(alpha: 0.35)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                PhosphorIconsFill.shieldCheck,
                size: 20,
                color: colors.success,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bebas Biaya Diagnosis Ulang (Rp 0)',
                      style: AppTypography.tabularStyle(
                        textTheme.bodySecondary.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Pemeriksaan sebelumnya pada Ref #${draft.originalOrderId} tetap valid tanpa biaya diagnosis kedua.',
                      style: textTheme.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.surfaceSoft,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                draft.serviceTitle,
                style: textTheme.bodyPrimary.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Ringkasan Diagnosa Lalu: ${draft.diagnosisSummary}',
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
              if (draft.requiredSpareparts.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Suku Cadang yang Diperlukan:',
                  style: textTheme.microLabel.copyWith(color: colors.textMuted),
                ),
                const SizedBox(height: AppSpacing.xs),
                for (final sp in draft.requiredSpareparts)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: colors.surfaceCard,
                      borderRadius: AppRadius.inputAll,
                      border: Border.all(color: colors.border),
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        Text(
                          sp.name,
                          style: textTheme.caption.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${sp.quantity} Unit (${sp.source == SparepartSource.provider ? 'Disediakan Bengkel' : sp.source.shortLabel})',
                          style: textTheme.caption.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              if (draft.savedAddressLabel.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Icon(
                      PhosphorIconsRegular.mapPin,
                      size: 14,
                      color: colors.primaryBright,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        draft.savedAddressLabel,
                        style: textTheme.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Pilih Jadwal Kunjungan Baru',
          style: textTheme.caption.copyWith(
            color: colors.textMuted,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (var i = 0; i < _dateOptions.length; i++)
              _DraftOptionChip(
                label: _formatDate(_dateOptions[i]),
                selected: _selectedDateIndex == i,
                onTap: () => setState(() => _selectedDateIndex = i),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Pilih Slot Waktu',
          style: textTheme.caption.copyWith(
            color: colors.textMuted,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final slot in _slots)
              _DraftOptionChip(
                label: slot,
                selected: _selectedSlot == slot,
                onTap: () => setState(() => _selectedSlot = slot),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        CheckboxListTile(
          key: const Key('worker_followup_check_condition'),
          value: _confirmCondition,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          onChanged: (v) => setState(() {
            _confirmCondition = v ?? false;
            if (_confirmCondition && _confirmSparepartReady) {
              _showValidation = false;
            }
          }),
          title: Text(
            'Saya mengonfirmasi bahwa kondisi unit fisik saat ini belum berubah sejak pemeriksaan terakhir.',
            style: textTheme.caption.copyWith(color: colors.textPrimary),
          ),
        ),
        CheckboxListTile(
          key: const Key('worker_followup_check_sparepart'),
          value: _confirmSparepartReady,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          onChanged: (v) => setState(() {
            _confirmSparepartReady = v ?? false;
            if (_confirmCondition && _confirmSparepartReady) {
              _showValidation = false;
            }
          }),
          title: Text(
            'Suku cadang yang diperlukan telah dipastikan siap untuk dipasang oleh teknisi pada jadwal kunjungan baru.',
            style: textTheme.caption.copyWith(color: colors.textPrimary),
          ),
        ),
        if (_showValidation) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Centang kedua kotak konfirmasi sebelum melanjutkan.',
            style: textTheme.caption.copyWith(
              color: colors.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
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
              child: ServioButton.primary(
                label: 'Konfirmasi Lanjutkan Perbaikan',
                icon: PhosphorIconsBold.checkCircle,
                onPressed: _submit,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DraftOptionChip extends StatelessWidget {
  const _DraftOptionChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Material(
      type: MaterialType.transparency,
      borderRadius: AppRadius.inputAll,
      child: Ink(
        decoration: BoxDecoration(
          color: selected ? colors.primary : colors.surfaceSoft,
          borderRadius: AppRadius.inputAll,
          border: Border.all(
            color: selected ? colors.primary : colors.border,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.inputAll,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Text(
              label,
              style: textTheme.caption.copyWith(
                color: selected
                    ? ServioColorTokens.onPrimary
                    : colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
