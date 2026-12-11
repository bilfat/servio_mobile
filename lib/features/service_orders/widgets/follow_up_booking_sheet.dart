import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../controllers/service_order_controller.dart';
import '../models/service_order_models.dart';

/// Opens the Rp 0 survey-free follow-up booking sheet (`FollowUpOrderDraftModal`).
Future<ServiceOrderModel?> showFollowUpBookingSheet(
  BuildContext context, {
  required ServiceOrderController controller,
  required ServiceOrderModel sourceOrder,
}) async {
  final created = await ServioBottomSheet.show<ServiceOrderModel>(
    context,
    title: 'Booking Lanjutan Bebas Survei',
    subtitle: '${sourceOrder.orderNumber} · ${sourceOrder.serviceTitle}',
    child: FollowUpBookingSheet(
      controller: controller,
      sourceOrder: sourceOrder,
    ),
  );
  if (created != null && context.mounted) {
    Navigator.of(context).pushNamed(RouteNames.orderDetail(created.id));
  }
  return created;
}

/// Interactive Rp 0 follow-up order draft sheet for `CANCELLED_SPAREPART_UNAVAILABLE`.
class FollowUpBookingSheet extends StatefulWidget {
  const FollowUpBookingSheet({
    super.key,
    required this.controller,
    required this.sourceOrder,
  });

  final ServiceOrderController controller;
  final ServiceOrderModel sourceOrder;

  @override
  State<FollowUpBookingSheet> createState() => _FollowUpBookingSheetState();
}

class _FollowUpBookingSheetState extends State<FollowUpBookingSheet> {
  static const List<String> _slots = <String>[
    '08:00 WIB',
    '09:00 WIB',
    '10:00 WIB',
    '11:00 WIB',
    '13:00 WIB',
    '14:00 WIB',
    '15:00 WIB',
    '16:00 WIB',
    '17:00 WIB',
  ];

  late final List<DateTime> _dateOptions;
  int _selectedDateIdx = 1;
  String _selectedSlot = '10:00 WIB';
  bool _confirmFreeSurvey = false;
  bool _confirmPartReady = false;
  bool _showValidation = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _dateOptions = List<DateTime>.generate(
      5,
      (i) => today.add(Duration(days: i)),
    );

    final draft = widget.sourceOrder.followUpDraft;
    final recSlot = draft?.recommendedSlot?.trim();
    if (recSlot != null && recSlot.isNotEmpty) {
      final matchedSlot = _slots.cast<String?>().firstWhere(
        (s) => s!.toLowerCase().startsWith(recSlot.toLowerCase().split(' ').first),
        orElse: () => null,
      );
      if (matchedSlot != null) {
        _selectedSlot = matchedSlot;
      }
    }

    final recDateRaw = draft?.recommendedDate?.trim();
    if (recDateRaw != null && recDateRaw.isNotEmpty) {
      final parsed = DateTime.tryParse(recDateRaw);
      if (parsed != null) {
        final local = parsed.toLocal();
        final idx = _dateOptions.indexWhere(
          (d) =>
              d.year == local.year &&
              d.month == local.month &&
              d.day == local.day,
        );
        if (idx >= 0) {
          _selectedDateIdx = idx;
        }
      }
    }
  }

  String _formatDateLabel(DateTime date) {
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
    final formatted = '${date.day} ${months[date.month - 1]} ${date.year}';
    if (diff == 0) return 'Hari ini, $formatted';
    if (diff == 1) return 'Besok, $formatted';
    return formatted;
  }

  DateTime _buildScheduledStartAt() {
    final day = _dateOptions[_selectedDateIdx];
    final hourPart = _selectedSlot.split(':').first;
    final hour = int.tryParse(hourPart) ?? 10;
    return DateTime(day.year, day.month, day.day, hour, 0);
  }

  void _openChat() {
    AppMotion.lightHaptic();
    final order = widget.sourceOrder;
    final hasWorker = order.workerId?.trim().isNotEmpty ?? false;
    final targetLabel = order.workerName ?? order.providerName;
    Navigator.of(context).pushNamed(
      RouteNames.chatWith(
        orderId: order.id,
        target: targetLabel,
        partnerId: hasWorker ? order.workerId : order.providerId,
        partnerName: targetLabel,
        partnerRole: hasWorker ? 'technician' : 'provider',
        organizationId: order.providerId,
      ),
    );
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!_confirmFreeSurvey || !_confirmPartReady) {
      AppMotion.lightHaptic();
      setState(() => _showValidation = true);
      return;
    }

    AppMotion.mediumHaptic();
    setState(() => _isSubmitting = true);

    final startAt = _buildScheduledStartAt();
    final endAt = startAt.add(const Duration(hours: 2));
    final created = await widget.controller.confirmFollowUpBookingRemote(
      fromOrderId: widget.sourceOrder.id,
      dateLabel: _formatDateLabel(_dateOptions[_selectedDateIdx]),
      timeSlot: _selectedSlot,
      scheduledStartAt: startAt,
      scheduledEndAt: endAt,
      notes: widget.sourceOrder.followUpDraft?.notes,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (created == null) {
      FloatingToast.show(
        context,
        message:
            widget.controller.syncError ??
            'Gagal mengonfirmasi booking lanjutan.',
        type: ToastType.error,
      );
      return;
    }

    FloatingToast.show(
      context,
      message: 'Booking lanjutan ${created.orderNumber} dibuat (Rp 0).',
      type: ToastType.success,
    );
    Navigator.of(context).pop(created);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final draft = widget.sourceOrder.followUpDraft;
    final hasDraftNotes = draft?.notes?.trim().isNotEmpty == true;
    final hasRecDate = draft?.recommendedDate?.trim().isNotEmpty == true;
    final hasRecSlot = draft?.recommendedSlot?.trim().isNotEmpty == true;
    final requiredParts = draft?.requiredSpareparts ?? const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.successSubtle,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.success.withValues(alpha: 0.3)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                PhosphorIconsFill.sealCheck,
                size: 22,
                color: colors.success,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Biaya Survei/Diagnosa: Rp 0 (Bebas Survei)',
                      style: AppTypography.tabularStyle(
                        textTheme.bodySecondary.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Berlaku khusus order yang dibatalkan karena kekosongan sparepart.',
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
        if (hasDraftNotes ||
            hasRecDate ||
            hasRecSlot ||
            requiredParts.isNotEmpty) ...[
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
                  'Usulan Lanjutan Teknisi',
                  style: textTheme.caption.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (hasDraftNotes) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    draft!.notes!.trim(),
                    style: textTheme.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
                if (hasRecDate || hasRecSlot) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Rekomendasi Teknisi: ${draft?.recommendedDate ?? '-'}'
                    '${hasRecSlot ? ' · ${draft!.recommendedSlot}' : ''}',
                    style: textTheme.microLabel.copyWith(
                      color: colors.primaryBright,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                if (requiredParts.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final part in requiredParts)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: colors.skyLight,
                            borderRadius: AppRadius.pillAll,
                            border: Border.all(
                              color: colors.primaryBright.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            part.specification?.trim().isNotEmpty == true
                                ? '${part.name} (${part.specification!.trim()})'
                                : part.name,
                            style: textTheme.microLabel.copyWith(
                              color: colors.primaryBright,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        Text(
          'Pilih Tanggal Kunjungan',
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
              _ChoiceChipTile(
                label: _formatDateLabel(_dateOptions[i]),
                selected: _selectedDateIdx == i,
                onTap: () {
                  AppMotion.selectionHaptic();
                  setState(() => _selectedDateIdx = i);
                },
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Pilih Slot Jam (08:00 – 17:00)',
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
              _ChoiceChipTile(
                label: slot,
                selected: _selectedSlot == slot,
                onTap: () {
                  AppMotion.selectionHaptic();
                  setState(() => _selectedSlot = slot);
                },
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _AgreementBox(
          label:
              'Saya memahami kunjungan lanjutan ini bebas biaya survei (Rp 0).',
          checked: _confirmFreeSurvey,
          onChanged: (v) {
            AppMotion.selectionHaptic();
            setState(() {
              _confirmFreeSurvey = v;
              if (_confirmFreeSurvey && _confirmPartReady) {
                _showValidation = false;
              }
            });
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        _AgreementBox(
          label:
              'Saya siap melanjutkan jadwal pemasangan/perbaikan saat teknisi tiba.',
          checked: _confirmPartReady,
          onChanged: (v) {
            AppMotion.selectionHaptic();
            setState(() {
              _confirmPartReady = v;
              if (_confirmFreeSurvey && _confirmPartReady) {
                _showValidation = false;
              }
            });
          },
        ),
        if (_showValidation && (!_confirmFreeSurvey || !_confirmPartReady)) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Harap centang kedua pernyataan konfirmasi di atas.',
            style: textTheme.caption.copyWith(
              color: colors.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        ServioButton.outline(
          key: const Key('followup_chat_worker_btn'),
          label: 'Chat Teknisi',
          icon: PhosphorIconsRegular.chatCircleText,
          onPressed: _isSubmitting ? null : _openChat,
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioButton.primary(
          label: 'Buat Booking Lanjutan (Rp 0)',
          icon: PhosphorIconsRegular.calendarCheck,
          isLoading: _isSubmitting,
          onPressed: _isSubmitting ? null : _submit,
        ),
      ],
    );
  }
}

class _ChoiceChipTile extends StatelessWidget {
  const _ChoiceChipTile({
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

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.inputAll,
        child: Ink(
          decoration: BoxDecoration(
            color: selected ? colors.skyLight : colors.surfaceSoft,
            borderRadius: AppRadius.inputAll,
            border: Border.all(
              color: selected ? colors.primaryBright : colors.border,
              width: selected ? 1.5 : 1,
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
                style: AppTypography.tabularStyle(
                  textTheme.caption.copyWith(
                    color: selected ? colors.primaryBright : colors.textPrimary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AgreementBox extends StatelessWidget {
  const _AgreementBox({
    required this.label,
    required this.checked,
    required this.onChanged,
  });

  final String label;
  final bool checked;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.inputAll,
        child: Ink(
          decoration: BoxDecoration(
            color: colors.surfaceSoft,
            borderRadius: AppRadius.inputAll,
            border: Border.all(
              color: checked ? colors.primaryBright : colors.border,
            ),
          ),
          child: InkWell(
            onTap: () => onChanged(!checked),
            borderRadius: AppRadius.inputAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                children: [
                  Checkbox(
                    value: checked,
                    onChanged: (v) => onChanged(v ?? false),
                  ),
                  Expanded(
                    child: Text(
                      label,
                      style: textTheme.caption.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
