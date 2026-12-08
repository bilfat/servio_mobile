import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/qr_matrix_preview.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../product_orders/models/product_order_enums.dart';
import '../../product_orders/models/product_order_models.dart';

/// Payment instruction panel supporting QRIS, Mandiri Bill, and bank Virtual Accounts.
class PaymentInstructionPanel extends StatelessWidget {
  const PaymentInstructionPanel({
    super.key,
    required this.checkout,
    required this.onRegenerateQr,
    this.qrStringOverride,
    this.vaNumberOverride,
  });

  final CheckoutGroupModel checkout;
  final VoidCallback onRegenerateQr;
  final String? qrStringOverride;
  final String? vaNumberOverride;

  static const String _mandiriBillerCode = '70012';
  static const String _mandiriBillerName = 'SERVIO_MANDIRI_BILL';

  String _numericDigits() {
    final digits = checkout.id.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.padLeft(6, '0');
  }

  String _vaNumberFor(ProductPaymentChannel channel) {
    final liveVa = vaNumberOverride?.trim();
    if (liveVa != null && liveVa.isNotEmpty) {
      return liveVa;
    }
    final digits = _numericDigits();
    final prefix = switch (channel) {
      ProductPaymentChannel.vaBca => '8801',
      ProductPaymentChannel.vaBri => '8881',
      ProductPaymentChannel.vaBni => '8808',
      ProductPaymentChannel.vaPermata => '8965',
      ProductPaymentChannel.vaMandiri => '8902',
      ProductPaymentChannel.qris => '8800',
    };
    return '$prefix 0812 $digits';
  }

  String _mandiriBillKey() {
    final liveVa = vaNumberOverride?.trim();
    if (liveVa != null && liveVa.isNotEmpty) {
      return liveVa;
    }
    return '8902${_numericDigits()}';
  }

  Future<void> _copyToClipboard(
    BuildContext context, {
    required String value,
    required String toastMessage,
  }) async {
    AppMotion.lightHaptic();
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    FloatingToast.show(context, message: toastMessage, type: ToastType.info);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final channel = checkout.paymentChannel;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                channel == ProductPaymentChannel.qris
                    ? PhosphorIconsFill.qrCode
                    : PhosphorIconsFill.bank,
                size: 20,
                color: colors.primaryBright,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Instruksi Pembayaran · ${channel.label}',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (channel == ProductPaymentChannel.qris)
            _QrisInstructionBody(
              checkout: checkout,
              qrStringOverride: qrStringOverride,
              onRegenerateQr: onRegenerateQr,
            )
          else if (channel.isMandiriBill)
            _MandiriBillBody(
              billerCode: _mandiriBillerCode,
              billerName: _mandiriBillerName,
              billKey: _mandiriBillKey(),
              onCopyBillerCode: () => _copyToClipboard(
                context,
                value: _mandiriBillerCode,
                toastMessage: 'Kode Biller Mandiri disalin ke clipboard.',
              ),
              onCopyBillKey: () => _copyToClipboard(
                context,
                value: _mandiriBillKey(),
                toastMessage: 'Bill Key Mandiri disalin ke clipboard.',
              ),
            )
          else
            _VirtualAccountBody(
              channelLabel: channel.label,
              vaNumber: _vaNumberFor(channel),
              onCopyVa: () => _copyToClipboard(
                context,
                value: _vaNumberFor(channel).replaceAll(' ', ''),
                toastMessage: 'Nomor VA ${channel.label} disalin ke clipboard.',
              ),
            ),
        ],
      ),
    );
  }
}

class _QrisInstructionBody extends StatelessWidget {
  const _QrisInstructionBody({
    required this.checkout,
    required this.onRegenerateQr,
    this.qrStringOverride,
  });

  final CheckoutGroupModel checkout;
  final VoidCallback onRegenerateQr;
  final String? qrStringOverride;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.surfaceSubtle,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.border),
          ),
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    Text(
                      'QRIS SERVIO Escrow',
                      style: textTheme.bodySecondary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    StatusBadge(
                      label: 'QR v${checkout.qrSeedVersion}',
                      tone: StatusBadgeTone.primary,
                      compact: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Center(
                child: QrMatrixPreview(
                  key: const ValueKey('product_qris_matrix_preview'),
                  seed: (qrStringOverride != null &&
                          qrStringOverride!.trim().isNotEmpty)
                      ? qrStringOverride!.trim()
                      : '${checkout.checkoutNumber}-V${checkout.qrSeedVersion}',
                  size: 132,
                  caption: (qrStringOverride != null &&
                          qrStringOverride!.trim().isNotEmpty)
                      ? 'QRIS SERVIO Escrow'
                      : '${checkout.checkoutNumber}-V${checkout.qrSeedVersion}',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Scan kode QRIS melalui GoPay, OVO, DANA, ShopeePay, atau aplikasi mobile banking apa pun.',
                textAlign: TextAlign.center,
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ServioButton.outline(
          label: 'Buat Ulang QR',
          icon: PhosphorIconsRegular.arrowsClockwise,
          onPressed: onRegenerateQr,
        ),
      ],
    );
  }
}

class _MandiriBillBody extends StatelessWidget {
  const _MandiriBillBody({
    required this.billerCode,
    required this.billerName,
    required this.billKey,
    required this.onCopyBillerCode,
    required this.onCopyBillKey,
  });

  final String billerCode;
  final String billerName;
  final String billKey;
  final VoidCallback onCopyBillerCode;
  final VoidCallback onCopyBillKey;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.surfaceSubtle,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Penyedia Jasa / Biller',
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: 2),
              Text(
                billerName,
                style: textTheme.bodyPrimary.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Divider(height: AppSpacing.lg, color: colors.border),
              Text(
                'Kode Biller',
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                billerCode,
                style: AppTypography.tabularStyle(
                  textTheme.h2.copyWith(color: colors.primaryBright),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              ServioButton.outline(
                label: 'Salin Kode',
                icon: PhosphorIconsRegular.copy,
                onPressed: onCopyBillerCode,
              ),
              Divider(height: AppSpacing.xl, color: colors.border),
              Text(
                'Bill Key',
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                billKey,
                style: AppTypography.tabularStyle(
                  textTheme.h2.copyWith(color: colors.textPrimary),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              ServioButton.outline(
                label: 'Salin Bill Key',
                icon: PhosphorIconsRegular.copy,
                onPressed: onCopyBillKey,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Buka Livin\' by Mandiri -> Bayar -> Multipayment -> pilih $billerName ($billerCode) dan masukkan Bill Key di atas.',
          style: textTheme.caption.copyWith(color: colors.textSecondary),
        ),
      ],
    );
  }
}

class _VirtualAccountBody extends StatelessWidget {
  const _VirtualAccountBody({
    required this.channelLabel,
    required this.vaNumber,
    required this.onCopyVa,
  });

  final String channelLabel;
  final String vaNumber;
  final VoidCallback onCopyVa;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.surfaceSubtle,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Nomor Virtual Account ($channelLabel)',
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                vaNumber,
                style: AppTypography.tabularStyle(
                  textTheme.h2.copyWith(color: colors.primaryBright),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              ServioButton.outline(
                label: 'Salin VA',
                icon: PhosphorIconsRegular.copy,
                onPressed: onCopyVa,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Transfer sesuai nominal Grand Total ke nomor Virtual Account di atas untuk verifikasi otomatis.',
          style: textTheme.caption.copyWith(color: colors.textSecondary),
        ),
      ],
    );
  }
}
