import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../product_orders/models/product_order_enums.dart';
import '../../product_orders/models/product_order_models.dart';

/// Dedicated terminal state view for `EXPIRED`, `CANCELLED`, and `FAILED` checkouts.
class PaymentTerminalStateView extends StatelessWidget {
  const PaymentTerminalStateView({
    super.key,
    required this.checkout,
    required this.onBackToOrders,
    required this.onShopAgain,
  });

  final CheckoutGroupModel checkout;
  final VoidCallback onBackToOrders;
  final VoidCallback onShopAgain;

  String _headlineFor(CheckoutPaymentStatus status) => switch (status) {
    CheckoutPaymentStatus.expired => 'Waktu Pembayaran Berakhir',
    CheckoutPaymentStatus.cancelled => 'Pesanan Dibatalkan',
    CheckoutPaymentStatus.failed => 'Pembayaran Gagal Diproses',
    _ => status.labelId,
  };

  String _descriptionFor(CheckoutPaymentStatus status) => switch (status) {
    CheckoutPaymentStatus.expired =>
      'Batas waktu pembayaran 6 jam telah terlewati. Silakan lakukan pemesanan ulang dari katalog produk.',
    CheckoutPaymentStatus.cancelled =>
      'Checkout dan seluruh pesanan toko terkait telah dibatalkan sebelum pembayaran diverifikasi.',
    CheckoutPaymentStatus.failed =>
      'Otorisasi kanal pembayaran tidak dapat diselesaikan. Silakan buat pesanan baru dengan metode pembayaran lain.',
    _ => '',
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final reason = checkout.cancelReason?.trim();

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      children: [
        GlassContainer(
          tier: GlassTier.solid,
          borderRadius: AppRadius.heroAll,
          padding: AppSpacing.heroPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: colors.errorSubtle,
                      borderRadius: AppRadius.inputAll,
                      border: Border.all(
                        color: colors.error.withValues(alpha: 0.35),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      PhosphorIconsFill.xCircle,
                      size: 28,
                      color: colors.error,
                    ),
                  ),
                  StatusBadge(
                    label: checkout.paymentStatus.labelId,
                    tone: StatusBadgeTone.error,
                    icon: PhosphorIconsFill.xCircle,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                _headlineFor(checkout.paymentStatus),
                style: textTheme.h1.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                _descriptionFor(checkout.paymentStatus),
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              if (reason != null && reason.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: colors.errorSubtle,
                    borderRadius: AppRadius.inputAll,
                    border: Border.all(
                      color: colors.error.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Alasan / Keterangan',
                        style: textTheme.caption.copyWith(
                          color: colors.error,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        reason,
                        style: textTheme.bodySecondary.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              Divider(height: AppSpacing.xl, color: colors.border),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Nomor Checkout',
                      style: textTheme.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    CurrencyFormatter.formatIdr(checkout.totalAmount),
                    style: AppTypography.tabularStyle(
                      textTheme.caption.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '${checkout.checkoutNumber} · ${checkout.paymentChannel.label}',
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Belanja Ulang',
          icon: PhosphorIconsRegular.shoppingBag,
          onPressed: onShopAgain,
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioButton.outline(
          label: 'Kembali ke Pesanan',
          icon: PhosphorIconsRegular.receipt,
          onPressed: onBackToOrders,
        ),
      ],
    );
  }
}

/// Modal bottom sheet prompting for a required cancellation reason (>= 5 characters).
class CancelUnpaidCheckoutSheet extends StatefulWidget {
  const CancelUnpaidCheckoutSheet({
    super.key,
    required this.checkoutNumber,
  });

  final String checkoutNumber;

  /// Shows the cancellation sheet and returns the validated reason, or `null` if dismissed.
  static Future<String?> show(
    BuildContext context, {
    required String checkoutNumber,
  }) {
    return ServioBottomSheet.show<String>(
      context,
      title: 'Batalkan Pesanan',
      subtitle: 'Batalkan seluruh checkout $checkoutNumber sebelum dibayar',
      child: CancelUnpaidCheckoutSheet(checkoutNumber: checkoutNumber),
    );
  }

  @override
  State<CancelUnpaidCheckoutSheet> createState() =>
      _CancelUnpaidCheckoutSheetState();
}

class _CancelUnpaidCheckoutSheetState extends State<CancelUnpaidCheckoutSheet> {
  final TextEditingController _reasonController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _reasonController.text.trim();
    if (trimmed.length < 5) {
      setState(() {
        _errorText = 'Alasan pembatalan minimal 5 karakter.';
      });
      return;
    }
    Navigator.of(context).pop(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Semua pesanan toko dalam grup checkout ini akan ikut dibatalkan.',
          style: textTheme.bodySecondary.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        ServioTextField(
          controller: _reasonController,
          label: 'Alasan Pembatalan',
          hint: 'Contoh: Ingin mengubah produk atau alamat pengiriman',
          maxLines: 3,
          errorText: _errorText,
          onChanged: (_) {
            if (_errorText != null) {
              setState(() => _errorText = null);
            }
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.secondary(
          label: 'Konfirmasi Batalkan',
          icon: PhosphorIconsRegular.xCircle,
          onPressed: _submit,
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioButton.outline(
          label: 'Kembali',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
