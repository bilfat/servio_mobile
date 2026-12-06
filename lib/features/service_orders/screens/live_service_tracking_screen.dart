import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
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
import '../controllers/service_order_controller.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';
import '../widgets/simulated_route_map_card.dart';
import '../widgets/tracking_status_sections.dart';

/// Focused Live Tracking Teknisi screen (`CUST-14`, `/tracking/service/:orderId`).
class LiveServiceTrackingScreen extends StatefulWidget {
  const LiveServiceTrackingScreen({
    super.key,
    required this.orderId,
    this.serviceOrderController,
  });

  final String orderId;
  final ServiceOrderController? serviceOrderController;

  @override
  State<LiveServiceTrackingScreen> createState() =>
      _LiveServiceTrackingScreenState();
}

class _LiveServiceTrackingScreenState extends State<LiveServiceTrackingScreen> {
  ServiceOrderController? _ownedController;
  Timer? _autoRefreshTimer;
  bool _autoRefreshEnabled = false;

  ServiceOrderController get _controller =>
      widget.serviceOrderController ??
      (_ownedController ??= ServiceOrderController());

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    _ownedController?.dispose();
    super.dispose();
  }

  void _toggleAutoRefresh(bool enabled) {
    AppMotion.selectionHaptic();
    _autoRefreshTimer?.cancel();
    _autoRefreshTimer = null;
    setState(() => _autoRefreshEnabled = enabled);
    if (enabled) {
      _autoRefreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
        if (!mounted) return;
        _controller.refreshTrackingTelemetry(widget.orderId);
      });
    }
  }

  void _manualRefresh() {
    AppMotion.lightHaptic();
    final updated = _controller.refreshTrackingTelemetry(widget.orderId);
    if (!mounted || updated == null) return;
    FloatingToast.show(
      context,
      message:
          'Telemetri diperbarui (${updated.trackingLastUpdatedLabel}) · Lat ${updated.trackingLat.toStringAsFixed(4)}',
      type: ToastType.info,
    );
  }

  void _toggleStaleSimulation(ServiceOrderModel order) {
    AppMotion.selectionHaptic();
    final nextStale = !order.isTelemetryStale;
    _controller.setTrackingStale(order.id, isStale: nextStale);
    if (!mounted) return;
    FloatingToast.show(
      context,
      message: nextStale
          ? 'Simulasi sinyal GPS terhenti (TRACKING_STALE) aktif.'
          : 'Sinyal GPS kembali normal.',
      type: nextStale ? ToastType.warning : ToastType.success,
    );
  }

  bool _canAdvanceTracking(ServiceOrderModel order) {
    if (order.subStatus.isTerminal) return false;
    if (order.trackingStatus == TrackingStatus.arrived) return false;
    return order.subStatus == ServiceOrderSubStatus.workerAccepted ||
        order.subStatus == ServiceOrderSubStatus.workerOtw ||
        order.subStatus == ServiceOrderSubStatus.workerArrived;
  }

  Future<void> _copyTrackingLink(ServiceOrderModel order) async {
    AppMotion.lightHaptic();
    final url = 'https://servio.id${RouteNames.trackingService(order.id)}';
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    FloatingToast.show(
      context,
      message: 'Link tracking disalin ke clipboard.',
      type: ToastType.info,
    );
  }

  void _openChat(ServiceOrderModel order) {
    AppMotion.lightHaptic();
    Navigator.of(context).pushNamed(
      RouteNames.chat,
      arguments: {
        'orderId': order.id,
        'target': order.workerName ?? order.providerName,
      },
    );
  }

  void _advanceStage(ServiceOrderModel order) {
    AppMotion.mediumHaptic();
    final updated = _controller.advanceTrackingStage(order.id);
    if (!mounted) return;
    if (updated == null) {
      FloatingToast.show(
        context,
        message: 'Pelacakan belum aktif untuk status pesanan ini.',
        type: ToastType.warning,
      );
      return;
    }
    FloatingToast.show(
      context,
      message: 'Status lokasi diperbarui: ${updated.trackingStatus.labelId}',
      type: ToastType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final order = _controller.findOrderById(widget.orderId);
        if (order == null) {
          return FocusedPageScaffold(
            title: 'Live Tracking Teknisi',
            subtitle: widget.orderId,
            body: EmptyStateView(
              title: 'Pesanan Tidak Ditemukan',
              message:
                  'Data pelacakan untuk pesanan "${widget.orderId}" tidak tersedia.',
              icon: PhosphorIconsRegular.mapPinLine,
              actionLabel: 'Kembali',
              onAction: () => Navigator.of(context).maybePop(),
            ),
          );
        }

        final isInactive =
            !order.trackingActive ||
            order.trackingStatus == TrackingStatus.inactive ||
            order.subStatus.isTerminal;
        final canAdvance = _canAdvanceTracking(order);

        return FocusedPageScaffold(
          title: 'Live Tracking Teknisi',
          subtitle: '${order.orderNumber} · ${order.serviceTitle}',
          actions: [
            IconButton(
              key: const Key('tracking_refresh_button'),
              onPressed: _manualRefresh,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              tooltip: 'Refresh',
              icon: Icon(
                PhosphorIconsRegular.arrowsClockwise,
                size: 20,
                color: colors.primaryBright,
              ),
            ),
          ],
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              _TelemetryControlBar(
                order: order,
                autoRefreshEnabled: _autoRefreshEnabled,
                onToggleAutoRefresh: _toggleAutoRefresh,
                onToggleStale: () => _toggleStaleSimulation(order),
                colors: colors,
                textTheme: textTheme,
              ),
              const SizedBox(height: AppSpacing.md),
              if (order.isTelemetryStale) ...[
                StaleTelemetryBanner(
                  lastUpdatedLabel: order.trackingLastUpdatedLabel,
                  onRefresh: _manualRefresh,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (isInactive) ...[
                InactiveTelemetryBanner(order: order),
                const SizedBox(height: AppSpacing.md),
              ],
              SimulatedRouteMapCard(
                trackingStatus: order.trackingStatus,
                etaMinutes: order.trackingEtaMinutes,
                distanceKm: order.trackingDistanceKm,
                originLabel: order.providerName,
                destinationLabel: '${order.addressStreet}, ${order.cityLabel}',
                workerName: order.workerName,
                latitude: order.trackingLat,
                longitude: order.trackingLng,
                lastUpdatedLabel: order.trackingLastUpdatedLabel,
                isTelemetryStale: order.isTelemetryStale,
              ),
              const SizedBox(height: AppSpacing.md),
              TrackingStageProgressionCard(status: order.trackingStatus),
              const SizedBox(height: AppSpacing.md),
              TrackingWorkerSummaryCard(order: order),
              const SizedBox(height: AppSpacing.lg),
              ServioButton.primary(
                label: order.trackingStatus == TrackingStatus.arrived
                    ? 'Teknisi Sudah Tiba'
                    : 'Simulasikan Gerakan Teknisi',
                icon: PhosphorIconsRegular.navigationArrow,
                onPressed: canAdvance ? () => _advanceStage(order) : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: ServioButton.outline(
                      label: 'Salin Link Tracking',
                      icon: PhosphorIconsRegular.copy,
                      onPressed: () => _copyTrackingLink(order),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: ServioButton.secondary(
                      label: 'Chat Teknisi',
                      icon: PhosphorIconsRegular.chatCircleText,
                      onPressed: () => _openChat(order),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TelemetryControlBar extends StatelessWidget {
  const _TelemetryControlBar({
    required this.order,
    required this.autoRefreshEnabled,
    required this.onToggleAutoRefresh,
    required this.onToggleStale,
    required this.colors,
    required this.textTheme,
  });

  final ServiceOrderModel order;
  final bool autoRefreshEnabled;
  final ValueChanged<bool> onToggleAutoRefresh;
  final VoidCallback onToggleStale;
  final dynamic colors;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final c = context.servioColors;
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
                  key: const Key('tracking_last_updated_pill'),
                  label: 'Update: ${order.trackingLastUpdatedLabel}',
                  tone: order.isTelemetryStale
                      ? StatusBadgeTone.warning
                      : StatusBadgeTone.success,
                  icon: order.isTelemetryStale
                      ? PhosphorIconsFill.warning
                      : PhosphorIconsFill.broadcast,
                  compact: true,
                ),
                InkWell(
                  key: const Key('tracking_toggle_stale_button'),
                  onTap: onToggleStale,
                  borderRadius: AppRadius.pillAll,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: c.surfaceSoft,
                      borderRadius: AppRadius.pillAll,
                      border: Border.all(color: c.border),
                    ),
                    child: Text(
                      order.isTelemetryStale
                          ? 'Pulihkan Sinyal GPS'
                          : 'Simulasi Sinyal Stale',
                      style: textTheme.microLabel.copyWith(
                        color: c.primaryBright,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Icon(
                PhosphorIconsRegular.timer,
                size: 18,
                color: c.primaryBright,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Auto-Refresh 10 Detik',
                      style: textTheme.bodySecondary.copyWith(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      autoRefreshEnabled
                          ? 'Aktif · sinkronisasi koordinat tiap 10d'
                          : 'Nonaktif · tekan Refresh atau aktifkan simulasi',
                      style: textTheme.caption.copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                key: const Key('tracking_auto_refresh_toggle'),
                value: autoRefreshEnabled,
                onChanged: onToggleAutoRefresh,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
