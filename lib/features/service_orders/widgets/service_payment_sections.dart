import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/countdown_timer_pill.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/qr_matrix_preview.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';

/// Header amount + 30-minute countdown banner for [ServicePaymentScreen].
class ServicePaymentHeaderCard extends StatelessWidget {
  const ServicePaymentHeaderCard({
    super.key,
    required this.order,
    required this.isSurvey,
    required this.payableAmount,
    required this.remainingSeconds,
    required this.isPayable,
    required this.isCancelled,
  });

  final ServiceOrderModel order;
  final bool isSurvey;
  final int payableAmount;
  final int remainingSeconds;
  final bool isPayable;
  final bool isCancelled;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                StatusBadge(
                  label: isCancelled
                      ? order.subStatus.labelId
                      : isPayable
                      ? 'Menunggu Bayar'
                      : 'Lunas',
                  tone: isCancelled
                      ? StatusBadgeTone.error
                      : isPayable
                      ? StatusBadgeTone.warning
                      : StatusBadgeTone.success,
                ),
                if (isPayable && !isCancelled)
                  CountdownTimerPill(
                    remainingSeconds: remainingSeconds,
                    prefixLabel: 'Batas',
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            isSurvey ? 'Tagihan Biaya Survei' : 'Total Pelunasan Pengerjaan',
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            CurrencyFormatter.formatIdr(payableAmount),
            style: AppTypography.tabularStyle(
              textTheme.displayHero.copyWith(color: colors.primaryBright),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            order.serviceTitle,
            style: textTheme.bodySecondary.copyWith(color: colors.textPrimary),
          ),
        ],
      ),
    );
  }
}

/// 48dp+ tall payment method selector (`QRIS`, `BCA VA`, `Mandiri VA`, `GoPay`).
class PaymentChannelSelectorCard extends StatelessWidget {
  const PaymentChannelSelectorCard({
    super.key,
    required this.methods,
    required this.selected,
    required this.onSelect,
  });

  final List<ServicePaymentMethod> methods;
  final ServicePaymentMethod selected;
  final ValueChanged<ServicePaymentMethod> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pilih Kanal Pembayaran',
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final method in methods) ...[
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Material(
                type: MaterialType.transparency,
                borderRadius: AppRadius.inputAll,
                child: Ink(
                  decoration: BoxDecoration(
                    color: selected == method
                        ? colors.skyLight
                        : colors.surfaceSoft,
                    borderRadius: AppRadius.inputAll,
                    border: Border.all(
                      color: selected == method
                          ? colors.primaryBright
                          : colors.border,
                      width: selected == method ? 1.5 : 1.0,
                    ),
                  ),
                  child: InkWell(
                    onTap: () => onSelect(method),
                    borderRadius: AppRadius.inputAll,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.md,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            selected == method
                                ? PhosphorIconsFill.radioButton
                                : PhosphorIconsRegular.circle,
                            size: 18,
                            color: selected == method
                                ? colors.primaryBright
                                : colors.textMuted,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              method.label,
                              style: textTheme.bodySecondary.copyWith(
                                color: colors.textPrimary,
                                fontWeight: selected == method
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
            ),
            if (method != methods.last) const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
  }
}

/// Dynamic VA / Mandiri Bill copy box or simulated QRIS / GoPay instruction card.
class PaymentInstructionCard extends StatelessWidget {
  const PaymentInstructionCard({
    super.key,
    required this.method,
    required this.vaNumber,
    required this.onCopyVa,
    this.onCopyValue,
    this.qrStringOverride,
  });

  final ServicePaymentMethod method;
  final String vaNumber;
  final VoidCallback onCopyVa;
  final void Function(String value, String label)? onCopyValue;
  final String? qrStringOverride;

  static const String _mandiriBillerCode = '70012';

  String _mandiriBillKey() =>
      vaNumber.replaceAll(' ', '').padLeft(10, '0');

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final billKey = _mandiriBillKey();

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: method == ServicePaymentMethod.mandiriVa
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mandiri Bill · SERVIO_MANDIRI_BILL',
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Biller Code / Kode Perusahaan',
                  style: textTheme.caption.copyWith(color: colors.textSecondary),
                ),
                const SizedBox(height: 2),
                Text(
                  _mandiriBillerCode,
                  style: AppTypography.tabularStyle(
                    textTheme.h2.copyWith(color: colors.primaryBright),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                ServioButton.outline(
                  key: const ValueKey('service_copy_biller_code_btn'),
                  label: 'Salin Biller Code',
                  icon: PhosphorIconsRegular.copy,
                  onPressed: () {
                    if (onCopyValue != null) {
                      onCopyValue!(_mandiriBillerCode, 'Kode Biller Mandiri');
                    } else {
                      onCopyVa();
                    }
                  },
                ),
                Divider(height: AppSpacing.lg, color: colors.border),
                Text(
                  'Bill Key / Nomor Pembayaran',
                  style: textTheme.caption.copyWith(color: colors.textSecondary),
                ),
                const SizedBox(height: 2),
                Text(
                  billKey,
                  style: AppTypography.tabularStyle(
                    textTheme.h2.copyWith(color: colors.textPrimary),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                ServioButton.outline(
                  key: const ValueKey('service_copy_bill_key_btn'),
                  label: 'Salin Bill Key',
                  icon: PhosphorIconsRegular.copy,
                  onPressed: () {
                    if (onCopyValue != null) {
                      onCopyValue!(billKey, 'Bill Key Mandiri');
                    } else {
                      onCopyVa();
                    }
                  },
                ),
              ],
            )
          : method.isVirtualAccount
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nomor Virtual Account (${method.label})',
                  style: textTheme.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  vaNumber,
                  style: AppTypography.tabularStyle(
                    textTheme.h2.copyWith(color: colors.textPrimary),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ServioButton.outline(
                  label: 'Salin VA',
                  icon: PhosphorIconsRegular.copy,
                  onPressed: onCopyVa,
                ),
              ],
            )
          : method == ServicePaymentMethod.qris
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: QrMatrixPreview(
                    key: const ValueKey('service_qris_matrix_preview'),
                    seed: (qrStringOverride != null &&
                            qrStringOverride!.trim().isNotEmpty)
                        ? qrStringOverride!.trim()
                        : 'SVC-$vaNumber',
                    size: 112,
                    caption: 'QRIS SERVIO Escrow',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Scan kode QRIS melalui GoPay, OVO, DANA, atau mobile banking, lalu tekan "Cek Status Pembayaran".',
                  textAlign: TextAlign.center,
                  style: textTheme.caption.copyWith(color: colors.textSecondary),
                ),
              ],
            )
          : Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: colors.skyLight,
                    borderRadius: AppRadius.inputAll,
                    border: Border.all(color: colors.border),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    PhosphorIconsFill.wallet,
                    size: 36,
                    color: colors.primaryBright,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pembayaran Instan GoPay',
                        style: textTheme.bodySecondary.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Tekan "Cek Status Pembayaran" untuk mensimulasikan verifikasi transaksi instan.',
                        style: textTheme.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

/// Informational banner rendered when an order on [ServicePaymentScreen] is cancelled.
class ServicePaymentCancelledNotice extends StatelessWidget {
  const ServicePaymentCancelledNotice({super.key, required this.order});

  final ServiceOrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.errorSubtle,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.error.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            PhosphorIconsFill.xCircle,
            size: 22,
            color: colors.error,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tagihan Dibatalkan',
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  order.subStatus.nextStepHint,
                  style: textTheme.caption.copyWith(color: colors.textPrimary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
