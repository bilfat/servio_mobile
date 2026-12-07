import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/product_order_controller.dart';
import '../models/product_order_enums.dart';
import '../models/product_order_models.dart';
import '../widgets/pod_gallery_card.dart';
import '../widgets/shipment_courier_sections.dart';
import '../widgets/shipment_manifest_timeline.dart';

/// Focused Shipment Tracking screen (`CUST-20`, `/tracking/shipment/:shipmentId`).
class ShipmentTrackingScreen extends StatefulWidget {
  const ShipmentTrackingScreen({
    super.key,
    required this.shipmentId,
    this.productOrderController,
  });

  final String shipmentId;
  final ProductOrderController? productOrderController;

  @override
  State<ShipmentTrackingScreen> createState() => _ShipmentTrackingScreenState();
}

class _ShipmentTrackingScreenState extends State<ShipmentTrackingScreen> {
  ProductOrderController? _ownedController;

  ProductOrderController get _controller =>
      widget.productOrderController ??
      (_ownedController ??= ProductOrderController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasRemoteSupport) return;
      final order = _controller.findOrderByShipmentId(widget.shipmentId);
      if (order != null) {
        unawaited(_controller.syncOrderDetailRemote(order.id));
      } else {
        unawaited(_controller.syncOrdersFromRemote());
      }
    });
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  bool _canAdvance(ProductOrderModel order) {
    return switch (order.canonicalStatus) {
      CanonicalOrderStatus.confirmed ||
      CanonicalOrderStatus.processing ||
      CanonicalOrderStatus.packed ||
      CanonicalOrderStatus.delivering => true,
      _ => false,
    };
  }

  StatusBadgeTone _resolveTone(CanonicalOrderStatus status) => switch (status) {
    CanonicalOrderStatus.created ||
    CanonicalOrderStatus.paymentPending => StatusBadgeTone.warning,
    CanonicalOrderStatus.confirmed ||
    CanonicalOrderStatus.processing ||
    CanonicalOrderStatus.packed => StatusBadgeTone.primary,
    CanonicalOrderStatus.delivering => StatusBadgeTone.info,
    CanonicalOrderStatus.delivered ||
    CanonicalOrderStatus.completed => StatusBadgeTone.success,
    CanonicalOrderStatus.cancelled => StatusBadgeTone.error,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final order = _controller.findOrderByShipmentId(widget.shipmentId);
        if (order == null) {
          return FocusedPageScaffold(
            title: 'Tracking Pengiriman',
            body: EmptyStateView(
              icon: PhosphorIconsRegular.truck,
              title: 'Pengiriman Tidak Ditemukan',
              message:
                  'Data pengiriman "${widget.shipmentId}" tidak ditemukan atau belum tersedia.',
              actionLabel: 'Kembali',
              onAction: () => Navigator.of(context).maybePop(),
            ),
          );
        }

        final canAdvance = _canAdvance(order);

        return FocusedPageScaffold(
          title: 'Tracking Pengiriman',
          subtitle: '${order.orderNumber} · ${order.merchantName}',
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              GlassContainer(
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
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                PhosphorIconsFill.truck,
                                size: 22,
                                color: colors.info,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Flexible(
                                child: Text(
                                  order.courier.label,
                                  style: textTheme.h3.copyWith(
                                    color: colors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          StatusBadge(
                            label: order.canonicalStatus.labelId,
                            tone: _resolveTone(order.canonicalStatus),
                            compact: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${order.courier.etaLabel} · Jarak ${order.distanceKm.toStringAsFixed(1)} km',
                      style: AppTypography.tabularStyle(
                        textTheme.caption.copyWith(color: colors.textSecondary),
                      ),
                    ),
                    if (order.courierDriverName != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        order.courierDriverPhone != null
                            ? 'Kurir: ${order.courierDriverName} (${order.courierDriverPhone})'
                            : 'Kurir: ${order.courierDriverName}',
                        style: textTheme.bodySecondary.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ],
                    Divider(height: AppSpacing.lg, color: colors.border),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Nomor Resi Pengiriman',
                                style: textTheme.caption.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                              Text(
                                order.trackingCode,
                                style: AppTypography.tabularStyle(
                                  textTheme.h3.copyWith(
                                    color: colors.primaryBright,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () async {
                            AppMotion.selectionHaptic();
                            await Clipboard.setData(
                              ClipboardData(text: order.trackingCode),
                            );
                            if (!context.mounted) return;
                            FloatingToast.show(
                              context,
                              message: 'Nomor resi ${order.trackingCode} disalin',
                              type: ToastType.success,
                            );
                          },
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          tooltip: 'Salin Nomor Resi',
                          icon: Icon(
                            PhosphorIconsRegular.copy,
                            size: 20,
                            color: colors.primaryBright,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ShipmentCourierSections(order: order),
                  ],
                ),
              ),
              if (order.failedAttempts.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                DeliveryAttemptsCard(attempts: order.failedAttempts),
              ],
              if (order.pod != null) ...[
                const SizedBox(height: AppSpacing.md),
                PodGalleryCard(
                  pod: order.pod!,
                  title: 'Bukti Penerimaan (POD)',
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              ShipmentManifestTimeline(checkpoints: order.checkpoints),
              const SizedBox(height: AppSpacing.lg),
              if (_controller.hasRemoteSupport)
                ServioButton.primary(
                  label: 'Perbarui Status Pengiriman',
                  icon: PhosphorIconsRegular.arrowsClockwise,
                  onPressed: () async {
                    AppMotion.mediumHaptic();
                    final refreshed = await _controller.syncOrderDetailRemote(
                      order.id,
                    );
                    if (!context.mounted || refreshed == null) return;
                    FloatingToast.show(
                      context,
                      message:
                          'Status pengiriman: ${refreshed.canonicalStatus.labelId}',
                      type: ToastType.info,
                    );
                  },
                )
              else
                ServioButton.primary(
                  label: canAdvance
                      ? 'Simulasikan Langkah Pengiriman Berikutnya'
                      : 'Pengiriman Sudah Mencapai Status Akhir',
                  icon: PhosphorIconsRegular.fastForward,
                  onPressed: canAdvance
                      ? () {
                          AppMotion.mediumHaptic();
                          final updated = _controller.advanceShipmentCheckpoint(
                            order.shipmentId,
                          );
                          if (!context.mounted || updated == null) return;
                          FloatingToast.show(
                            context,
                            message:
                                'Status pengiriman diperbarui: ${updated.canonicalStatus.labelId}',
                            type: ToastType.success,
                          );
                        }
                      : null,
                ),
            ],
          ),
        );
      },
    );
  }
}
