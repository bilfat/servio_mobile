import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../after_sales/controllers/after_sales_controller.dart';
import '../controllers/service_order_controller.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';
import '../widgets/complete_summary_sheet.dart';
import '../widgets/confirm_completion_sheet.dart';
import '../widgets/current_order_status_panel.dart';
import '../widgets/diagnosis_review_sheet.dart';
import '../widgets/follow_up_booking_sheet.dart';
import '../widgets/order_action_sheets.dart';
import '../widgets/reschedule_proposal_sheet.dart';
import '../widgets/service_legacy_sheets.dart';
import '../widgets/service_order_info_cards.dart';
import '../widgets/service_stage_banner.dart';
import '../widgets/service_timeline_card.dart';
import '../widgets/sparepart_source_sheet.dart';

/// Callback signature for Task 5 interactive order detail modals.
typedef OrderModalCallback =
    void Function(BuildContext context, ServiceOrderModel order);

/// Focused `05B` Service Order Detail screen (`CUST-13`, `/orders/:orderId`).
class ServiceOrderDetailScreen extends StatefulWidget {
  const ServiceOrderDetailScreen({
    super.key,
    required this.orderId,
    this.serviceOrderController,
    this.afterSalesController,
    this.onOpenDiagnosisModal,
    this.onOpenSparepartModal,
    this.onOpenConfirmCompletionModal,
    this.onOpenCompleteSummaryModal,
    this.onOpenActivityHistoryModal,
    this.onOpenFollowUpModal,
    this.onOpenCancelModal,
    this.onOpenPaymentModal,
    this.onOpenWarrantyModal,
    this.onOpenReviewModal,
  });

  final String orderId;
  final ServiceOrderController? serviceOrderController;
  final AfterSalesController? afterSalesController;
  final OrderModalCallback? onOpenDiagnosisModal;
  final OrderModalCallback? onOpenSparepartModal;
  final OrderModalCallback? onOpenConfirmCompletionModal;
  final OrderModalCallback? onOpenCompleteSummaryModal;
  final OrderModalCallback? onOpenActivityHistoryModal;
  final OrderModalCallback? onOpenFollowUpModal;
  final OrderModalCallback? onOpenCancelModal;
  final OrderModalCallback? onOpenPaymentModal;
  final OrderModalCallback? onOpenWarrantyModal;
  final OrderModalCallback? onOpenReviewModal;

  @override
  State<ServiceOrderDetailScreen> createState() =>
      _ServiceOrderDetailScreenState();
}

class _ServiceOrderDetailScreenState extends State<ServiceOrderDetailScreen> {
  ServiceOrderController? _ownedController;

  ServiceOrderController get _controller =>
      widget.serviceOrderController ??
      (_ownedController ??= ServiceOrderController());

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  bool get _isLegacyPrefix {
    final normalized = widget.orderId.trim().toUpperCase();
    return normalized.startsWith('SRV-') ||
        normalized.startsWith('SC-') ||
        normalized.startsWith('#SRV-') ||
        normalized.startsWith('#SC-');
  }

  ServiceOrderModel? _resolveOrder() {
    final direct = _controller.findOrderById(widget.orderId);
    if (direct != null) return direct;
    final trimmed = widget.orderId.trim().toUpperCase();
    for (final order in _controller.orders) {
      final cleanNumber = order.orderNumber.replaceFirst('#', '').toUpperCase();
      if (cleanNumber == trimmed || order.id.toUpperCase() == trimmed) {
        return order;
      }
    }
    return null;
  }

  bool _hasAssignedWorker(ServiceOrderModel order) {
    final hasName = order.workerName != null && order.workerName!.trim().isNotEmpty;
    if (!hasName) return false;
    return order.subStatus != ServiceOrderSubStatus.unassigned &&
        order.subStatus != ServiceOrderSubStatus.assignedPending;
  }

  void _openChat(BuildContext context, {required String targetLabel}) {
    Navigator.of(context).pushNamed(
      RouteNames.chat,
      arguments: {'orderId': widget.orderId, 'target': targetLabel},
    );
  }

  void _showFeedback(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _handleAction(
    BuildContext context,
    ServiceOrderModel order,
    OrderStatusActionType action,
  ) {
    void invokeOrDefault(
      OrderModalCallback? override,
      VoidCallback defaultModal,
    ) {
      if (override != null) {
        override(context, order);
      } else {
        defaultModal();
      }
    }

    switch (action) {
      case OrderStatusActionType.payNow:
        invokeOrDefault(
          widget.onOpenPaymentModal,
          () => showServicePaymentSheet(
            context,
            controller: _controller,
            orderId: order.id,
          ),
        );
      case OrderStatusActionType.trackTechnician:
        Navigator.of(context).pushNamed(RouteNames.trackingService(order.id));
      case OrderStatusActionType.reviewDiagnosis:
        invokeOrDefault(
          widget.onOpenDiagnosisModal,
          () => showDiagnosisReviewSheet(
            context,
            controller: _controller,
            orderId: order.id,
          ),
        );
      case OrderStatusActionType.changeSparepartSource:
        invokeOrDefault(
          widget.onOpenSparepartModal,
          () => showSparepartSourceSheet(
            context,
            controller: _controller,
            orderId: order.id,
          ),
        );
      case OrderStatusActionType.confirmCompletion:
        invokeOrDefault(
          widget.onOpenConfirmCompletionModal,
          () => showConfirmCompletionSheet(
            context,
            controller: _controller,
            orderId: order.id,
          ),
        );
      case OrderStatusActionType.viewProof:
        Navigator.of(context).pushNamed(RouteNames.proofReview(order.id));
      case OrderStatusActionType.rebookSurveyFree:
        invokeOrDefault(
          widget.onOpenFollowUpModal,
          () => showFollowUpBookingSheet(
            context,
            controller: _controller,
            sourceOrder: order,
          ),
        );
      case OrderStatusActionType.claimWarranty:
        invokeOrDefault(
          widget.onOpenWarrantyModal,
          () => showWarrantyClaimQuickSheet(
            context,
            order: order,
            afterSalesController: widget.afterSalesController,
          ),
        );
      case OrderStatusActionType.giveReview:
        invokeOrDefault(
          widget.onOpenReviewModal,
          () => showOrderReviewSheet(
            context,
            controller: _controller,
            orderId: order.id,
          ),
        );
      case OrderStatusActionType.cancelOrder:
        invokeOrDefault(
          widget.onOpenCancelModal,
          () => showCancelOrderSheet(
            context,
            controller: _controller,
            orderId: order.id,
          ),
        );
      case OrderStatusActionType.viewSpayRefund:
        Navigator.of(context).pushNamed(RouteNames.spay);
      case OrderStatusActionType.openSummary:
        invokeOrDefault(
          widget.onOpenCompleteSummaryModal,
          () => showCompleteSummarySheet(context, order: order),
        );
      case OrderStatusActionType.openHistory:
        invokeOrDefault(
          widget.onOpenActivityHistoryModal,
          () => showOrderActivityHistorySheet(context, order: order),
        );
      case OrderStatusActionType.respondReschedule:
        showRescheduleProposalSheet(
          context,
          controller: _controller,
          order: order,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final order = _resolveOrder();

        if (order == null) {
          return FocusedPageScaffold(
            title: 'Detail Pesanan',
            subtitle: widget.orderId,
            body: EmptyStateView(
              title: 'Pesanan Jasa Tidak Ditemukan',
              message: _isLegacyPrefix
                  ? 'ID legacy "${widget.orderId}" tidak terhubung dengan pesanan 05B aktif.'
                  : 'Pesanan dengan ID "${widget.orderId}" tidak ditemukan atau telah dihapus.',
              icon: PhosphorIconsRegular.magnifyingGlass,
              actionLabel: 'Kembali',
              onAction: () => Navigator.of(context).maybePop(),
            ),
          );
        }

        final showWorker = _hasAssignedWorker(order);
        final allowReviewActions =
            order.subStatus == ServiceOrderSubStatus.waitingCustomerConsent ||
            order.subStatus == ServiceOrderSubStatus.inPersonConsentRecorded;

        return FocusedPageScaffold(
          title: order.orderNumber,
          subtitle: order.serviceTitle,
          actions: [
            IconButton(
              onPressed: () =>
                  _openChat(context, targetLabel: order.providerName),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              tooltip: 'Chat Provider',
              icon: Icon(
                PhosphorIconsRegular.storefront,
                size: 20,
                color: colors.textPrimary,
              ),
            ),
            if (showWorker)
              IconButton(
                onPressed: () => _openChat(
                  context,
                  targetLabel: order.workerName ?? 'Teknisi',
                ),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                tooltip: 'Chat Teknisi',
                icon: Icon(
                  PhosphorIconsRegular.chatCircleText,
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
              if (_isLegacyPrefix) ...[
                LegacyOrderCompatibilityBanner(
                  rawOrderId: widget.orderId,
                  onOpenPriceAdjustment: () => showLegacyPriceAdjustmentSheet(
                    context,
                    controller: _controller,
                    order: order,
                  ),
                  onOpenSparepartRecommendation: () =>
                      showPartnerSparepartRecommendationSheet(
                        context,
                        controller: _controller,
                        order: order,
                      ),
                  onOpenInvoice: () =>
                      showOfficialInvoiceSheet(context, order: order),
                  onOpenDispute: () => showStructuredDisputeSheet(
                    context,
                    controller: _controller,
                    order: order,
                  ),
                  onRebook: () =>
                      triggerLegacyCustomerRebook(context, order: order),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              ServiceStageBanner(order: order),
              if (order.subStatus ==
                  ServiceOrderSubStatus.rescheduleProposed) ...[
                const SizedBox(height: AppSpacing.md),
                RescheduleProposalCard(
                  order: order,
                  onRespond: () => _handleAction(
                    context,
                    order,
                    OrderStatusActionType.respondReschedule,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              CurrentOrderStatusPanel(
                order: order,
                onAction: (action) => _handleAction(context, order, action),
                onOpenSummary: () => _handleAction(
                  context,
                  order,
                  OrderStatusActionType.openSummary,
                ),
                onOpenHistory: () => _handleAction(
                  context,
                  order,
                  OrderStatusActionType.openHistory,
                ),
              ),
              if (showWorker) ...[
                const SizedBox(height: AppSpacing.md),
                AssignedWorkerCard(
                  order: order,
                  onChatWorker: () => _openChat(
                    context,
                    targetLabel: order.workerName ?? 'Teknisi',
                  ),
                  onCallWorker: () => _showFeedback(
                    context,
                    'Menghubungi ${order.workerName ?? 'Teknisi'} (${order.workerPhone ?? '-'})',
                  ),
                ),
              ],
              if (order.diagnosis != null) ...[
                const SizedBox(height: AppSpacing.md),
                DiagnosisSummaryCard(
                  diagnosis: order.diagnosis!,
                  showReviewActions: allowReviewActions,
                  onReviewDiagnosis: () => _handleAction(
                    context,
                    order,
                    OrderStatusActionType.reviewDiagnosis,
                  ),
                  onChangeSparepartSource: () => _handleAction(
                    context,
                    order,
                    OrderStatusActionType.changeSparepartSource,
                  ),
                ),
              ],
              if (order.proof != null) ...[
                const SizedBox(height: AppSpacing.md),
                WorkProofCard(
                  proof: order.proof!,
                  onViewProofScreen: () => _handleAction(
                    context,
                    order,
                    OrderStatusActionType.viewProof,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              ServiceTimelineCard(
                order: order,
                onOpenHistory: () => _handleAction(
                  context,
                  order,
                  OrderStatusActionType.openHistory,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              PaymentBreakdownCard(order: order),
              const SizedBox(height: AppSpacing.md),
              OrderOverviewCard(order: order),
              if (order.mainStatus == ServiceOrderMainStatus.completed) ...[
                const SizedBox(height: AppSpacing.md),
                ServioButton.outline(
                  label: 'Ulasan Lengkap',
                  icon: PhosphorIconsRegular.starHalf,
                  onPressed: () => Navigator.of(
                    context,
                  ).pushNamed(RouteNames.orderReview(order.id)),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: ServioButton.outline(
                      label: 'Ringkasan A–I',
                      icon: PhosphorIconsRegular.fileText,
                      onPressed: () => _handleAction(
                        context,
                        order,
                        OrderStatusActionType.openSummary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: ServioButton.outline(
                      label: 'Riwayat',
                      icon: PhosphorIconsRegular.clockCounterClockwise,
                      onPressed: () => _handleAction(
                        context,
                        order,
                        OrderStatusActionType.openHistory,
                      ),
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
