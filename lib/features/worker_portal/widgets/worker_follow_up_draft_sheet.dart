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
import '../../service_orders/models/service_order_models.dart';

/// Proposal-only follow-up payload submitted by Worker to `POST /worker/tasks/{id}/follow-up-draft`.
class WorkerFollowUpProposal {
  const WorkerFollowUpProposal({
    required this.notes,
    required this.recommendedParts,
    required this.recommendedDate,
    required this.recommendedSlot,
  });

  final String notes;
  final List<String> recommendedParts;
  final String recommendedDate;
  final String recommendedSlot;

  Map<String, dynamic> toPayload({String? diagnosisSummary}) => <String, dynamic>{
    'notes': notes,
    if (recommendedParts.isNotEmpty) 'recommended_parts': recommendedParts,
    'recommended_date': recommendedDate,
    'recommended_slot': recommendedSlot,
    if (diagnosisSummary != null && diagnosisSummary.trim().isNotEmpty)
      'diagnosis_summary': diagnosisSummary.trim(),
  };
}

/// Worker Proposal-Only Follow-Up Draft Modal (`FollowupOrderDraft` creator).
class WorkerFollowUpDraftSheet extends StatefulWidget {
  const WorkerFollowUpDraftSheet({
    super.key,
    required this.order,
    this.draft,
    this.onChatCustomer,
  });

  final ServiceOrderModel order;
  final WorkerFollowUpDraftModel? draft;
  final VoidCallback? onChatCustomer;

  static Future<WorkerFollowUpProposal?> show(
    BuildContext context, {
    required ServiceOrderModel order,
    WorkerFollowUpDraftModel? draft,
    VoidCallback? onChatCustomer,
  }) {
    return ServioBottomSheet.show<WorkerFollowUpProposal>(
      context,
      title: 'Usulkan Kunjungan Lanjutan (Rp 0)',
      subtitle: 'Order ${order.orderNumber} · ${order.serviceTitle}',
      child: WorkerFollowUpDraftSheet(
        order: order,
        draft: draft,
        onChatCustomer: onChatCustomer,
      ),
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

  static const List<String> _commonSparepartPresets = <String>[
    'Kapasitor 35uF',
    'Modul PCB Inverter',
    'Kompresor Unit',
    'Freon R32',
    'Sensor Thermistor',
  ];

  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _customPartController = TextEditingController();
  late final List<DateTime> _dateOptions;
  late final List<String> _partCatalog;
  final Set<String> _selectedParts = <String>{};
  int _selectedDateIndex = 1;
  String _selectedSlot = _slots.first;
  String? _notesError;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _dateOptions = List<DateTime>.generate(
      4,
      (i) => today.add(Duration(days: i)),
    );

    final prefilledNotes = widget.draft?.notes?.trim();
    if (prefilledNotes != null && prefilledNotes.isNotEmpty) {
      _notesController.text = prefilledNotes;
    }

    final initialParts = <String>{};
    if (widget.draft != null) {
      for (final sp in widget.draft!.requiredSpareparts) {
        if (sp.name.trim().isNotEmpty) initialParts.add(sp.name.trim());
      }
    }
    if (widget.order.diagnosis != null) {
      for (final sp in widget.order.diagnosis!.spareparts) {
        if (sp.name.trim().isNotEmpty) initialParts.add(sp.name.trim());
      }
    }
    _selectedParts.addAll(initialParts);
    _partCatalog = <String>{
      ...initialParts,
      ..._commonSparepartPresets,
    }.toList(growable: true);

    final recSlot = widget.draft?.recommendedSlot?.trim();
    if (recSlot != null && _slots.contains(recSlot)) {
      _selectedSlot = recSlot;
    }
    final recDate = widget.draft?.recommendedDate?.trim();
    if (recDate != null && recDate.isNotEmpty) {
      for (var i = 0; i < _dateOptions.length; i++) {
        if (_toIsoDate(_dateOptions[i]) == recDate) {
          _selectedDateIndex = i;
          break;
        }
      }
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    _customPartController.dispose();
    super.dispose();
  }

  String _toIsoDate(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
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

  void _addCustomPart() {
    final part = _customPartController.text.trim();
    if (part.isEmpty) return;
    setState(() {
      if (!_partCatalog.contains(part)) {
        _partCatalog.add(part);
      }
      _selectedParts.add(part);
      _customPartController.clear();
    });
  }

  void _submit() {
    final notes = _notesController.text.trim();
    if (notes.length < 3) {
      AppMotion.lightHaptic();
      setState(
        () => _notesError =
            'Catatan alasan lanjutan wajib diisi minimal 3 karakter.',
      );
      FloatingToast.show(
        context,
        message: 'Catatan alasan lanjutan minimal 3 karakter.',
        type: ToastType.error,
      );
      return;
    }

    AppMotion.mediumHaptic();
    Navigator.of(context).pop(
      WorkerFollowUpProposal(
        notes: notes,
        recommendedParts: _selectedParts.toList(growable: false),
        recommendedDate: _toIsoDate(_dateOptions[_selectedDateIndex]),
        recommendedSlot: _selectedSlot,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final diagSummary =
        widget.draft?.diagnosisSummary ??
        widget.order.diagnosis?.findings ??
        widget.order.issueDetails;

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
                      'Draft usulan dikirim ke pelanggan untuk memilih dan mengonfirmasi jadwal kunjungan lanjutan.',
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
                widget.order.serviceTitle,
                style: textTheme.bodyPrimary.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Ringkasan Diagnosa: $diagSummary',
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ServioTextField(
          key: const Key('worker_followup_notes_field'),
          controller: _notesController,
          label: 'Alasan & Catatan Tindak Lanjut *',
          hint: 'Contoh: Menunggu pengadaan Relay Overload baru dari gudang...',
          maxLines: 3,
          errorText: _notesError,
          onChanged: (_) {
            if (_notesError != null) setState(() => _notesError = null);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Suku Cadang yang Dibutuhkan (Opsional)',
          style: textTheme.caption.copyWith(
            color: colors.textMuted,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final part in _partCatalog)
              FilterChip(
                label: Text(part),
                selected: _selectedParts.contains(part),
                onSelected: (selected) => setState(() {
                  if (selected) {
                    _selectedParts.add(part);
                  } else {
                    _selectedParts.remove(part);
                  }
                }),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: ServioTextField(
                key: const Key('worker_followup_custom_part_field'),
                controller: _customPartController,
                hint: 'Tambah nama sparepart lainnya...',
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            IconButton(
              key: const Key('worker_followup_add_part_btn'),
              onPressed: _addCustomPart,
              tooltip: 'Tambah Sparepart',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(
                PhosphorIconsFill.plusCircle,
                color: colors.primaryBright,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Rekomendasi Tanggal Kunjungan',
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
          'Rekomendasi Slot Waktu',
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
        ServioButton.workerHighContrast(
          key: const Key('worker_followup_submit_btn'),
          label: 'Kirim Draft Follow-Up ke Pelanggan',
          icon: PhosphorIconsBold.paperPlaneTilt,
          onPressed: _submit,
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: ServioButton.outline(
                label: 'Batal',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            if (widget.onChatCustomer != null) ...[
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: ServioButton.secondary(
                  key: const Key('worker_followup_chat_btn'),
                  label: 'Chat Pelanggan',
                  icon: PhosphorIconsRegular.chatCircleText,
                  onPressed: () {
                    Navigator.of(context).pop();
                    widget.onChatCustomer!();
                  },
                ),
              ),
            ],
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
