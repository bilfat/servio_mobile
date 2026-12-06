import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_button.dart';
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

  ServiceOrderController get _controller =>
      widget.serviceOrderController ??
      (_ownedController ??= ServiceOrderController());

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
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
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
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
