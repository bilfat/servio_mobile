import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_glass.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_photo_preview_art.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/product_order_summary_model.dart';
import 'order_mini_progress_bar.dart';

/// Order summary card for `Pesanan Barang` (`05A`) in `OrdersHubTab` (`CUST-12`).
class ProductOrderCard extends StatelessWidget {
  const ProductOrderCard({
    super.key,
    required this.order,
    this.onTap,
    this.onQuickAction,
    this.quickActionLabel,
    this.quickActionIcon,
  });

  final ProductOrderSummaryModel order;
  final VoidCallback? onTap;
  final VoidCallback? onQuickAction;
  final String? quickActionLabel;
  final IconData? quickActionIcon;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;
    final textTheme = context.servioText;
    final tone = _resolveTone();
    final palette = StatusBadge.resolveToneColors(colors, tone);
    final primaryItem = order.items.isNotEmpty ? order.items.first : null;
    final cta = _resolveQuickAction();

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: AppRadius.cardAll,
        border: Border.all(
          color: palette.foreground.withValues(alpha: 0.22),
          width: AppGlass.borderWidth,
        ),
        boxShadow: AppShadows.card(isDark),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.cardAll,
        child: InkWell(
          onTap: onTap ?? () => _showOrderSummarySheet(context),
          borderRadius: AppRadius.cardAll,
          child: Padding(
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
                      Text(
                        order.orderNumber,
                        style: AppTypography.tabularStyle(
                          textTheme.caption.copyWith(
                            color: colors.textMuted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      StatusBadge(
                        label: order.status.labelId,
                        tone: _resolveTone(),
                        icon: _resolveStatusIcon(),
                        compact: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: palette.background,
                        borderRadius: AppRadius.inputAll,
                        border: Border.all(
                          color: palette.foreground.withValues(alpha: 0.24),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        PhosphorIconsFill.package,
                        size: 22,
                        color: palette.foreground,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            primaryItem?.title ?? 'Pesanan Produk SERVIO',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.h3.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          if (primaryItem != null)
                            Text(
                              order.items.length > 1
                                  ? '${primaryItem.variantName} · ${primaryItem.quantity}x (+${order.items.length - 1} item lainnya)'
                                  : '${primaryItem.variantName} · ${primaryItem.quantity}x',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySecondary.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '${order.merchantName} · ${order.courierName}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.caption.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                          if (_hasInlineBadges) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Wrap(
                              spacing: AppSpacing.xs,
                              runSpacing: AppSpacing.xs,
                              children: [
                                if (order.status ==
                                    ProductOrderStatus.belumBayar)
                                  StatusBadge(
                                    label: _resolvePaymentSlaLabel(),
                                    tone: StatusBadgeTone.warning,
                                    icon: PhosphorIconsFill.clockCountdown,
                                    compact: true,
                                  ),
                                if (order.status ==
                                        ProductOrderStatus.diproses &&
                                    order.cancellationRequestPending)
                                  const StatusBadge(
                                    label: 'SLA: 12 Jam Operasional',
                                    tone: StatusBadgeTone.warning,
                                    icon: PhosphorIconsFill.clockCountdown,
                                    compact: true,
                                  ),
                                if (order.partnerReviewReply != null &&
                                    order.partnerReviewReply!
                                        .trim()
                                        .isNotEmpty)
                                  const StatusBadge(
                                    label: 'Ada Balasan Toko',
                                    tone: StatusBadgeTone.info,
                                    icon: PhosphorIconsFill.chatCircleText,
                                    compact: true,
                                  ),
                              ],
                            ),
                          ],
                          if (order.podPhotoLabels.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.sm),
                            _InlinePodPreviewStrip(
                              labels: order.podPhotoLabels,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                OrderMiniProgressBar(
                  key: ValueKey('order_mini_progress_${order.id}'),
                  currentStep: _resolveProgressStep(),
                  labels: const ['Order', 'Kemas', 'Kirim', 'Tuntas'],
                  accentColor: palette.foreground,
                  isCancelled: order.status == ProductOrderStatus.batal,
                ),
                Divider(height: AppSpacing.lg, color: colors.border),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total (${order.totalQuantity} barang)',
                            style: textTheme.microLabel.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            CurrencyFormatter.formatIdr(order.totalAmount),
                            style: AppTypography.tabularStyle(
                              textTheme.h3.copyWith(
                                color: colors.primaryBright,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          _CardCompactButton(
                            label: 'Chat Toko',
                            icon: PhosphorIconsRegular.chatDots,
                            isPrimary: false,
                            onTap: () {
                              AppMotion.lightHaptic();
                              Navigator.of(context).pushNamed(
                                RouteNames.chatWith(
                                  orderId: order.id,
                                  target: order.merchantName,
                                  partnerId: order.merchantId,
                                  partnerName: order.merchantName,
                                  partnerRole: 'merchant',
                                  organizationId: order.merchantId,
                                ),
                              );
                            },
                          ),
                          _CardCompactButton(
                            label: quickActionLabel ?? cta.label,
                            icon: quickActionIcon ?? cta.icon,
                            isPrimary: cta.isPrimary,
                            onTap:
                                onQuickAction ??
                                () => _showOrderSummarySheet(context),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool get _hasInlineBadges =>
      order.status == ProductOrderStatus.belumBayar ||
      (order.status == ProductOrderStatus.diproses &&
          order.cancellationRequestPending) ||
      (order.partnerReviewReply != null &&
          order.partnerReviewReply!.trim().isNotEmpty);

  String _resolvePaymentSlaLabel() {
    final deadline = order.paymentDeadline;
    if (deadline == null) return 'Batas Bayar 6 Jam';
    final diff = deadline.difference(DateTime.now());
    if (diff.isNegative) return 'Batas 6 Jam Berakhir';
    final hours = diff.inHours;
    final mins = diff.inMinutes % 60;
    return 'Sisa ${hours}j ${mins}m (6 Jam)';
  }

  int _resolveProgressStep() => switch (order.status) {
    ProductOrderStatus.belumBayar => 1,
    ProductOrderStatus.diproses => 2,
    ProductOrderStatus.dikirim || ProductOrderStatus.tiba => 3,
    ProductOrderStatus.selesai || ProductOrderStatus.penilaian => 4,
    ProductOrderStatus.batal => 1,
  };

  StatusBadgeTone _resolveTone() => switch (order.status) {
    ProductOrderStatus.belumBayar => StatusBadgeTone.warning,
    ProductOrderStatus.diproses => StatusBadgeTone.primary,
    ProductOrderStatus.dikirim => StatusBadgeTone.info,
    ProductOrderStatus.tiba => StatusBadgeTone.success,
    ProductOrderStatus.selesai => StatusBadgeTone.success,
    ProductOrderStatus.batal => StatusBadgeTone.error,
    ProductOrderStatus.penilaian => StatusBadgeTone.secondary,
  };

  IconData _resolveStatusIcon() => switch (order.status) {
    ProductOrderStatus.belumBayar => PhosphorIconsFill.creditCard,
    ProductOrderStatus.diproses => PhosphorIconsFill.package,
    ProductOrderStatus.dikirim => PhosphorIconsFill.truck,
    ProductOrderStatus.tiba => PhosphorIconsFill.mapPin,
    ProductOrderStatus.selesai => PhosphorIconsFill.checkCircle,
    ProductOrderStatus.batal => PhosphorIconsFill.xCircle,
    ProductOrderStatus.penilaian => PhosphorIconsFill.star,
  };

  ({String label, IconData icon, bool isPrimary}) _resolveQuickAction() =>
      switch (order.status) {
        ProductOrderStatus.belumBayar => (
          label: 'Bayar Sekarang',
          icon: PhosphorIconsRegular.creditCard,
          isPrimary: true,
        ),
        ProductOrderStatus.diproses => (
          label: 'Lihat Detail',
          icon: PhosphorIconsRegular.caretRight,
          isPrimary: false,
        ),
        ProductOrderStatus.dikirim => (
          label: 'Lacak Paket',
          icon: PhosphorIconsRegular.truck,
          isPrimary: true,
        ),
        ProductOrderStatus.tiba => (
          label: 'Konfirmasi Terima',
          icon: PhosphorIconsRegular.checkCircle,
          isPrimary: true,
        ),
        ProductOrderStatus.selesai || ProductOrderStatus.penilaian => (
          label: order.isReviewed ? 'Lihat Detail' : 'Beri Nilai',
          icon: order.isReviewed
              ? PhosphorIconsRegular.caretRight
              : PhosphorIconsRegular.star,
          isPrimary: !order.isReviewed,
        ),
        ProductOrderStatus.batal => (
          label: 'Lihat Detail',
          icon: PhosphorIconsRegular.caretRight,
          isPrimary: false,
        ),
      };

  Future<void> _showOrderSummarySheet(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            0,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Ringkasan ${order.orderNumber}',
                style: textTheme.h2.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${order.merchantName} · Resi: ${order.trackingCode}',
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.md),
              for (final item in order.items) ...[
                Text(
                  '${item.title} (${item.variantName}) × ${item.quantity}',
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
              const SizedBox(height: AppSpacing.md),
              ServioButton.primary(
                label: 'Tutup',
                onPressed: () => Navigator.of(sheetContext).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InlinePodPreviewStrip extends StatelessWidget {
  const _InlinePodPreviewStrip({required this.labels});

  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final preview = labels.take(3).toList(growable: false);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: colors.successSubtle,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.success.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < preview.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            SizedBox(
              width: 24,
              child: ServioPhotoPreviewArt(
                label: preview[i],
                kind: ServioPhotoArtKind.pod,
                height: 18,
              ),
            ),
          ],
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              '${labels.length} Foto POD',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.tabularStyle(
                textTheme.microLabel.copyWith(color: colors.success),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CardCompactButton extends StatelessWidget {
  const _CardCompactButton({
    required this.label,
    required this.icon,
    required this.isPrimary,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isPrimary;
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
            color: isPrimary ? colors.primary : colors.surfaceSoft,
            borderRadius: AppRadius.inputAll,
            border: isPrimary ? null : Border.all(color: colors.border),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.inputAll,
            child: Center(
              widthFactor: 1.0,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 16,
                      color: isPrimary
                          ? ServioColorTokens.onPrimary
                          : colors.primaryBright,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      label,
                      maxLines: 1,
                      style: textTheme.caption.copyWith(
                        color: isPrimary
                            ? ServioColorTokens.onPrimary
                            : colors.primaryBright,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
