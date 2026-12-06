import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../product_orders/models/product_order_enums.dart';

/// Reusable bottom sheet displaying active 05A payment channels (excluding refund-only S-Pay).
class PaymentChannelSelectorSheet extends StatelessWidget {
  const PaymentChannelSelectorSheet({
    super.key,
    required this.selected,
  });

  final ProductPaymentChannel selected;

  /// Opens the payment channel picker bottom sheet and returns the selected channel.
  static Future<ProductPaymentChannel?> show(
    BuildContext context, {
    required ProductPaymentChannel selected,
  }) {
    return ServioBottomSheet.show<ProductPaymentChannel>(
      context,
      title: 'Pilih Metode Pembayaran',
      subtitle: 'Pilih QRIS atau Virtual Account untuk menyelesaikan checkout',
      child: PaymentChannelSelectorSheet(selected: selected),
    );
  }

  String _subtitleFor(ProductPaymentChannel channel) {
    if (channel == ProductPaymentChannel.qris) {
      return 'Scan QR instan dari semua e-wallet & mobile banking';
    }
    if (channel.isMandiriBill) {
      return 'Pembayaran menggunakan Kode Biller & Bill Key';
    }
    return 'Verifikasi otomatis via Virtual Account';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < ProductPaymentChannel.values.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          _ChannelOptionTile(
            channel: ProductPaymentChannel.values[i],
            subtitle: _subtitleFor(ProductPaymentChannel.values[i]),
            isSelected: ProductPaymentChannel.values[i] == selected,
            onTap: () =>
                Navigator.of(context).pop(ProductPaymentChannel.values[i]),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: colors.surfaceSubtle,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.border),
          ),
          child: Text(
            'Biaya payment gateway disesuaikan secara transparan berdasarkan metode yang dipilih.',
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
        ),
      ],
    );
  }
}

class _ChannelOptionTile extends StatelessWidget {
  const _ChannelOptionTile({
    required this.channel,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  final ProductPaymentChannel channel;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Material(
      type: MaterialType.transparency,
      borderRadius: AppRadius.inputAll,
      child: InkWell(
        key: ValueKey('payment_channel_${channel.code}'),
        onTap: onTap,
        borderRadius: AppRadius.inputAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: isSelected ? colors.skyLight : colors.surfaceSubtle,
              borderRadius: AppRadius.inputAll,
              border: Border.all(
                color: isSelected ? colors.primaryBright : colors.border,
                width: isSelected ? 1.5 : 1.0,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? colors.primaryBright.withValues(alpha: 0.14)
                        : colors.surfaceCard,
                    borderRadius: AppRadius.xsAll,
                    border: Border.all(color: colors.border),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    channel == ProductPaymentChannel.qris
                        ? PhosphorIconsFill.qrCode
                        : PhosphorIconsFill.bank,
                    size: 20,
                    color: isSelected
                        ? colors.primaryBright
                        : colors.textSecondary,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        channel.label,
                        style: textTheme.bodyPrimary.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: textTheme.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      CurrencyFormatter.formatIdr(channel.gatewayFee),
                      style: AppTypography.tabularStyle(
                        textTheme.bodySecondary.copyWith(
                          color: isSelected
                              ? colors.primaryBright
                              : colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (isSelected)
                      Icon(
                        PhosphorIconsFill.checkCircle,
                        size: 16,
                        color: colors.primaryBright,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
