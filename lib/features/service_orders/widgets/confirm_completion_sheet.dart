import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../controllers/service_order_controller.dart';
import '../models/service_order_models.dart';

/// Opens the Escrow release & service completion confirmation sheet (`ConfirmServiceCompletionModal`).
Future<bool?> showConfirmCompletionSheet(
  BuildContext context, {
  required ServiceOrderController controller,
  required String orderId,
}) {
  return ServioBottomSheet.show<bool>(
    context,
    title: 'Konfirmasi Penyelesaian',
    subtitle: 'Pastikan hasil perbaikan sesuai sebelum melepas Escrow',
    child: ConfirmCompletionSheet(controller: controller, orderId: orderId),
  );
}

/// Mandatory 3-checkbox verification sheet before releasing Escrow funds to provider.
class ConfirmCompletionSheet extends StatefulWidget {
  const ConfirmCompletionSheet({
    super.key,
    required this.controller,
    required this.orderId,
  });

  final ServiceOrderController controller;
  final String orderId;

  @override
  State<ConfirmCompletionSheet> createState() => _ConfirmCompletionSheetState();
}

class _ConfirmCompletionSheetState extends State<ConfirmCompletionSheet> {
  final List<bool> _checks = <bool>[false, false, false];
  bool _showValidation = false;

  static const List<String> _statements = <String>[
    'Unit sudah berfungsi normal',
    'Teknisi telah membersihkan area kerja',
    'Saya siap melepas dana Escrow ke mitra',
  ];

  bool get _allChecked => _checks.every((value) => value);

  void _toggle(int index, bool value) {
    AppMotion.selectionHaptic();
    setState(() {
      _checks[index] = value;
      if (_allChecked) {
        _showValidation = false;
      }
    });
  }

  Future<void> _confirm() async {
    if (!_allChecked) {
      AppMotion.lightHaptic();
      setState(() => _showValidation = true);
      return;
    }

    AppMotion.mediumHaptic();
    final updated = widget.controller.hasRemoteSupport
        ? await widget.controller.completeOrderRemote(widget.orderId)
        : widget.controller.confirmCompletion(widget.orderId);
    if (!mounted) return;
    if (updated == null) {
      FloatingToast.show(
        context,
        message:
            widget.controller.syncError ??
            'Konfirmasi selesai tidak tersedia untuk status saat ini.',
        type: ToastType.error,
      );
      return;
    }
    FloatingToast.show(
      context,
      message: 'Pekerjaan selesai! Garansi & penyelesaian layanan tercatat.',
      type: ToastType.success,
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final ServiceOrderModel? order = widget.controller.findOrderById(
      widget.orderId,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (order != null) ...[
          Container(
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: colors.successSubtle,
              borderRadius: AppRadius.cardAll,
              border: Border.all(
                color: colors.success.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  PhosphorIconsFill.shieldCheck,
                  size: 22,
                  color: colors.success,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Perlindungan Escrow & Garansi ${order.warrantyDays} Hari',
                        style: textTheme.bodySecondary.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Dana sebesar ${CurrencyFormatter.formatIdr(order.grandTotal)} akan dilepas ke ${order.providerName}.',
                        style: AppTypography.tabularStyle(
                          textTheme.caption.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Text(
          'Checklist Verifikasi Wajib',
          style: textTheme.caption.copyWith(
            color: colors.textMuted,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (var i = 0; i < _statements.length; i++) ...[
          _ChecklistRow(
            label: _statements[i],
            checked: _checks[i],
            onChanged: (value) => _toggle(i, value),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (_showValidation && !_allChecked) ...[
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.errorSubtle,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.error.withValues(alpha: 0.35)),
            ),
            child: Text(
              'Harap centang semua 3 pernyataan verifikasi sebelum melanjutkan.',
              style: textTheme.caption.copyWith(
                color: colors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        const SizedBox(height: AppSpacing.xs),
        ServioButton.primary(
          label: 'Konfirmasi Pekerjaan Selesai',
          icon: PhosphorIconsRegular.sealCheck,
          onPressed: _confirm,
        ),
      ],
    );
  }
}

class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({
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
            color: checked ? colors.skyLight : colors.surfaceSoft,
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
                      style: textTheme.bodySecondary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: checked
                            ? FontWeight.w600
                            : FontWeight.w400,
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
