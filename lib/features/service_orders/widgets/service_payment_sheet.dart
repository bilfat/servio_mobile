import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/service_order_controller.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';

/// Opens the inline QRIS / VA / GoPay payment gateway sheet (`ServicePaymentSheet`).
Future<bool?> showServicePaymentSheet(
  BuildContext context, {
  required ServiceOrderController controller,
  required String orderId,
}) {
  return ServioBottomSheet.show<bool>(
    context,
    title: 'Pembayaran Layanan',
    subtitle: 'Pilih kanal pembayaran dan konfirmasi transaksi',
    child: ServicePaymentSheet(controller: controller, orderId: orderId),
  );
}

/// Interactive inline payment channel switcher and confirmation sheet.
class ServicePaymentSheet extends StatefulWidget {
  const ServicePaymentSheet({
    super.key,
    required this.controller,
    required this.orderId,
  });

  final ServiceOrderController controller;
  final String orderId;

  @override
  State<ServicePaymentSheet> createState() => _ServicePaymentSheetState();
}

class _ServicePaymentSheetState extends State<ServicePaymentSheet> {
  late ServicePaymentMethod _selectedMethod;

  @override
  void initState() {
    super.initState();
    final order = widget.controller.findOrderById(widget.orderId);
    _selectedMethod = order?.paymentMethod ?? ServicePaymentMethod.qris;
  }

  bool _isSurveyPayment(ServiceOrderModel order) =>
      order.subStatus == ServiceOrderSubStatus.diagnosisPending ||
      (!order.isSurveyPaid && order.diagnosis == null);

  int _payableAmount(ServiceOrderModel order) => _isSurveyPayment(order)
      ? order.surveyFee
      : order.remainingExecutionPayable;

  String _vaNumberFor(ServiceOrderModel order) {
    final digits = order.id.replaceAll(RegExp(r'[^0-9]'), '').padLeft(4, '0');
    final prefix = switch (_selectedMethod) {
      ServicePaymentMethod.bcaVa => '8801',
      ServicePaymentMethod.mandiriVa => '8902',
      ServicePaymentMethod.briVa => '8881',
      ServicePaymentMethod.bniVa => '8810',
      _ => '8800',
    };
    return '$prefix 0812 $digits';
  }

  Future<void> _copyVa(String vaNumber) async {
    AppMotion.lightHaptic();
    await Clipboard.setData(ClipboardData(text: vaNumber.replaceAll(' ', '')));
    if (!mounted) return;
    FloatingToast.show(
      context,
      message: 'Nomor VA disalin ke clipboard.',
      type: ToastType.info,
    );
  }

  void _confirmPayment(ServiceOrderModel order) {
    AppMotion.mediumHaptic();
    final updated = widget.controller.payOrder(
      order.id,
      method: _selectedMethod,
    );
    if (!mounted) return;
    if (updated == null) {
      FloatingToast.show(
        context,
        message: 'Pembayaran tidak tersedia untuk status saat ini.',
        type: ToastType.error,
      );
      return;
    }
    FloatingToast.show(
      context,
      message:
          'Pembayaran ${updated.orderNumber} via ${_selectedMethod.code} berhasil!',
      type: ToastType.success,
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final order = widget.controller.findOrderById(widget.orderId);

    if (order == null) {
      return EmptyStateView(
        title: 'Tagihan Tidak Ditemukan',
        message: 'Data pembayaran order tidak tersedia.',
        icon: PhosphorIconsRegular.receipt,
        actionLabel: 'Tutup',
        onAction: () => Navigator.of(context).pop(false),
      );
    }

    final isSurvey = _isSurveyPayment(order);
    final amount = _payableAmount(order);
    final vaNumber = _vaNumberFor(order);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.skyLight,
            borderRadius: AppRadius.cardAll,
            border: Border.all(
              color: colors.primaryBright.withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isSurvey ? 'Biaya Survei Awal' : 'Pelunasan Pengerjaan',
                      style: textTheme.caption.copyWith(
                        color: colors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      CurrencyFormatter.formatIdr(amount),
                      style: AppTypography.tabularStyle(
                        textTheme.h2.copyWith(color: colors.primaryBright),
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge(
                label: order.orderNumber,
                tone: StatusBadgeTone.primary,
                compact: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Pilih Metode Pembayaran',
          style: textTheme.caption.copyWith(
            color: colors.textMuted,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final method in ServicePaymentMethod.values) ...[
          _PaymentMethodTile(
            method: method,
            selected: _selectedMethod == method,
            onTap: () {
              AppMotion.selectionHaptic();
              setState(() => _selectedMethod = method);
            },
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        const SizedBox(height: AppSpacing.sm),
        if (_selectedMethod.isVirtualAccount)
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
                  'Nomor Virtual Account ${_selectedMethod.label}',
                  style: textTheme.caption.copyWith(color: colors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  vaNumber,
                  style: AppTypography.tabularStyle(
                    textTheme.h3.copyWith(color: colors.textPrimary),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ServioButton.outline(
                  label: 'Salin Nomor VA',
                  icon: PhosphorIconsRegular.copy,
                  onPressed: () => _copyVa(vaNumber),
                ),
              ],
            ),
          )
        else
          Container(
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: AppRadius.cardAll,
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                Icon(
                  PhosphorIconsFill.qrCode,
                  size: 36,
                  color: colors.primaryBright,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    'Kanal ${_selectedMethod.label} siap diverifikasi instan dengan perlindungan Escrow Servio.',
                    style: textTheme.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Konfirmasi Pembayaran',
          icon: PhosphorIconsRegular.checkCircle,
          onPressed: () => _confirmPayment(order),
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioButton.outline(
          label: 'Buka Halaman Pembayaran',
          icon: PhosphorIconsRegular.arrowSquareOut,
          onPressed: () {
            Navigator.of(context).pop(false);
            Navigator.of(context).pushNamed(RouteNames.servicePayment(order.id));
          },
        ),
      ],
    );
  }
}

class _PaymentMethodTile extends StatelessWidget {
  const _PaymentMethodTile({
    required this.method,
    required this.selected,
    required this.onTap,
  });

  final ServicePaymentMethod method;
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
              child: Row(
                children: [
                  Icon(
                    selected
                        ? PhosphorIconsFill.radioButton
                        : PhosphorIconsRegular.circle,
                    size: 18,
                    color: selected ? colors.primaryBright : colors.textMuted,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      method.label,
                      style: textTheme.bodySecondary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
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
