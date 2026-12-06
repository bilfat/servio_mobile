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
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/product_order_enums.dart';
import '../models/product_order_models.dart';

/// Courier-specific tracking & driver contact section shared by `ShipmentTrackingScreen` & `ProductOrderShippingCard`.
class ShipmentCourierSections extends StatelessWidget {
  const ShipmentCourierSections({
    super.key,
    required this.order,
    this.compact = false,
  });

  final ProductOrderModel order;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (order.courier == DeliveryCourierOption.gosend) {
      return _GoSendSection(order: order, compact: compact);
    }
    return _KurirTokoSection(order: order, compact: compact);
  }
}

class _GoSendSection extends StatelessWidget {
  const _GoSendSection({required this.order, required this.compact});

  final ProductOrderModel order;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    if (order.hasValidTrackingUrl) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: colors.infoSubtle,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.info.withValues(alpha: 0.3)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  PhosphorIconsFill.navigationArrow,
                  size: 18,
                  color: colors.info,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pelacakan GoSend Tersedia',
                        style: textTheme.caption.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Merchant melampirkan tautan pelacakan Gojek untuk resi ${order.trackingCode}.',
                        style: textTheme.microLabel.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ServioButton.primary(
            label: 'Lacak Pengiriman di Gojek',
            icon: PhosphorIconsRegular.arrowSquareOut,
            onPressed: () => _showGoSendPreviewSheet(context, order),
          ),
        ],
      );
    }

    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.warningSubtle,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.warning.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            PhosphorIconsFill.warningCircle,
            size: 18,
            color: colors.warning,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Link pelacakan belum tersedia',
                  style: textTheme.caption.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Merchant memesan GoSend secara manual melalui aplikasi Gojek, sehingga tautan pelacakan eksternal belum tersedia.',
                  style: textTheme.microLabel.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showGoSendPreviewSheet(
    BuildContext context,
    ProductOrderModel order,
  ) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final url = order.trackingUrl ?? '';

    AppMotion.lightHaptic();
    return ServioBottomSheet.show<void>(
      context,
      title: 'Pratinjau Pelacakan GoSend',
      subtitle: '${order.orderNumber} · Resi ${order.trackingCode}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusBadge(
                  label: 'GoSend Instant · ${order.courier.etaLabel}',
                  tone: StatusBadgeTone.info,
                  compact: true,
                ),
                const SizedBox(height: AppSpacing.sm),
                if (order.courierDriverName != null) ...[
                  Text(
                    'Driver: ${order.courierDriverName}',
                    style: textTheme.bodySecondary.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                Text(
                  'URL Pelacakan Gojek:',
                  style: textTheme.caption.copyWith(color: colors.textMuted),
                ),
                const SizedBox(height: 2),
                Text(
                  url,
                  style: AppTypography.tabularStyle(
                    textTheme.caption.copyWith(
                      color: colors.primaryBright,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ServioButton.primary(
            label: 'Salin Link GoSend',
            icon: PhosphorIconsRegular.copy,
            onPressed: () async {
              AppMotion.selectionHaptic();
              await Clipboard.setData(ClipboardData(text: url));
              if (!context.mounted) return;
              FloatingToast.show(
                context,
                message: 'Link pelacakan GoSend berhasil disalin.',
                type: ToastType.success,
              );
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}

class _KurirTokoSection extends StatelessWidget {
  const _KurirTokoSection({required this.order, required this.compact});

  final ProductOrderModel order;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final phone = order.driverPhone;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: double.infinity,
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.skyLight,
            borderRadius: AppRadius.inputAll,
            border: Border.all(
              color: colors.primaryBright.withValues(alpha: 0.28),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                PhosphorIconsFill.info,
                size: 18,
                color: colors.primaryBright,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pengiriman Sendiri Tanpa GPS',
                      style: textTheme.caption.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Pesanan diantar langsung oleh armada/staf ${order.merchantName} tanpa live GPS. Penjual memperbarui status pengantaran secara manual.',
                      style: textTheme.microLabel.copyWith(
                        color: colors.textSecondary,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (phone != null && phone.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: ServioButton.outline(
                  label: 'Telepon Driver',
                  icon: PhosphorIconsRegular.phone,
                  onPressed: () => _openDriverContactSheet(
                    context,
                    order: order,
                    isWhatsApp: false,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: ServioButton.primary(
                  label: 'WhatsApp Driver',
                  icon: PhosphorIconsRegular.whatsappLogo,
                  onPressed: () => _openDriverContactSheet(
                    context,
                    order: order,
                    isWhatsApp: true,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Future<void> _openDriverContactSheet(
    BuildContext context, {
    required ProductOrderModel order,
    required bool isWhatsApp,
  }) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final phone = order.driverPhone ?? '-';
    final driverName = order.courierDriverName ?? 'Kurir ${order.merchantName}';
    final waDraft =
        'Halo $driverName, saya pelanggan pesanan ${order.orderNumber} (${order.merchantName}). Mohon info posisi pengantaran paket ya.';

    AppMotion.lightHaptic();
    return ServioBottomSheet.show<void>(
      context,
      title: isWhatsApp ? 'WhatsApp Driver Toko' : 'Telepon Driver Toko',
      subtitle: '$driverName · ${order.orderNumber}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nomor Kontak Driver',
                  style: textTheme.caption.copyWith(color: colors.textMuted),
                ),
                const SizedBox(height: 2),
                Text(
                  phone,
                  style: AppTypography.tabularStyle(
                    textTheme.h3.copyWith(color: colors.primaryBright),
                  ),
                ),
                if (isWhatsApp) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Pratinjau Pesan WhatsApp:',
                    style: textTheme.caption.copyWith(color: colors.textMuted),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    waDraft,
                    style: textTheme.caption.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ServioButton.primary(
            label: isWhatsApp ? 'Salin Pesan & Nomor WA' : 'Salin Nomor Driver',
            icon: PhosphorIconsRegular.copy,
            onPressed: () async {
              AppMotion.selectionHaptic();
              await Clipboard.setData(
                ClipboardData(text: isWhatsApp ? '$phone\n$waDraft' : phone),
              );
              if (!context.mounted) return;
              FloatingToast.show(
                context,
                message: isWhatsApp
                    ? 'Nomor & draf WhatsApp driver disalin.'
                    : 'Nomor telepon driver $phone disalin.',
                type: ToastType.success,
              );
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}

/// Renders failed delivery attempts history (`Riwayat Percobaan Pengiriman`) when present.
class DeliveryAttemptsCard extends StatelessWidget {
  const DeliveryAttemptsCard({super.key, required this.attempts});

  final List<DeliveryAttemptModel> attempts;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    if (attempts.isEmpty) return const SizedBox.shrink();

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
                PhosphorIconsFill.warningOctagon,
                size: 20,
                color: colors.warning,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Riwayat Percobaan Pengiriman',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
              ),
              StatusBadge(
                label: '${attempts.length}x',
                tone: StatusBadgeTone.warning,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < attempts.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            Container(
              width: double.infinity,
              padding: AppSpacing.cardPadding,
              decoration: BoxDecoration(
                color: colors.warningSubtle,
                borderRadius: AppRadius.inputAll,
                border: Border.all(
                  color: colors.warning.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      Text(
                        'Percobaan ke-${attempts[i].attemptNumber}',
                        style: textTheme.caption.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        attempts[i].dateLabel,
                        style: AppTypography.tabularStyle(
                          textTheme.microLabel.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    attempts[i].reason,
                    style: textTheme.bodySecondary.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (attempts[i].note != null &&
                      attempts[i].note!.trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      attempts[i].note!,
                      style: textTheme.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
