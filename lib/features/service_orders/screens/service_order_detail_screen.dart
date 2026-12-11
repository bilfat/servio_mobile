import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/shopee_order_detail_cards.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../after_sales/controllers/after_sales_controller.dart';
import '../controllers/service_order_controller.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';
import '../widgets/complete_summary_sheet.dart';
import '../widgets/confirm_completion_sheet.dart';
import '../widgets/diagnosis_review_sheet.dart';
import '../widgets/follow_up_booking_sheet.dart';
import '../widgets/order_action_sheets.dart';
import '../widgets/order_status_hero_config.dart';
import '../widgets/reschedule_proposal_sheet.dart';
import '../widgets/service_legacy_sheets.dart';
import '../widgets/service_order_info_cards.dart';
import '../widgets/service_order_sticky_bar.dart';
import '../widgets/service_order_timeline_address_section.dart';
import '../widgets/service_selected_detail_card.dart';
import '../widgets/service_stage_banner.dart';
import '../widgets/service_timeline_card.dart';
import '../widgets/sparepart_source_sheet.dart';

/// Callback signature for interactive order detail modals.
typedef OrderModalCallback =
    void Function(BuildContext context, ServiceOrderModel order);

/// Focused `05B` Service Order Detail screen (`CUST-13`, `/orders/:orderId`) in Shopee-style layout.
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
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _controller.hasRemoteSupport) {
        unawaited(_controller.syncOrderDetailRemote(widget.orderId));
      }
    });
  }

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
    final hasName =
        order.workerName != null && order.workerName!.trim().isNotEmpty;
    if (!hasName) return false;
    return order.subStatus != ServiceOrderSubStatus.unassigned &&
        order.subStatus != ServiceOrderSubStatus.assignedPending;
  }

  void _openChat(
    BuildContext context, {
    required String targetLabel,
    required bool isTechnician,
  }) {
    final order = _resolveOrder();
    final String partnerId;
    final String partnerRole;
    if (isTechnician) {
      partnerId = order?.workerId?.trim() ?? '';
      partnerRole = 'technician';
    } else {
      final ownerId = order?.providerOwnerUserId?.trim() ?? '';
      final fallbackProviderId = order?.providerId.trim() ?? '';
      partnerId = ownerId.isNotEmpty ? ownerId : fallbackProviderId;
      partnerRole = 'provider';
    }
    Navigator.of(context).pushNamed(
      RouteNames.chatWith(
        orderId: widget.orderId,
        target: targetLabel,
        partnerId: partnerId.isNotEmpty ? partnerId : null,
        partnerName: targetLabel,
        partnerRole: partnerRole,
        organizationId: order?.providerId,
      ),
    );
  }

  void _showFeedback(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _openFullTimelineSheet(BuildContext context, ServiceOrderModel order) {
    ServioBottomSheet.show<void>(
      context,
      title: 'Timeline & Progres Layanan',
      subtitle:
          '${order.orderNumber} · Tahap ${order.currentStage.number} dari ${ServiceOrderStage.allStages.length}',
      child: Builder(
        builder: (sheetContext) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            ServiceStageBanner(order: order, initiallyExpanded: true),
            const SizedBox(height: AppSpacing.md),
            ServiceTimelineCard(
              order: order,
              initiallyExpanded: true,
              onOpenHistory: () {
                Navigator.of(sheetContext).pop();
                _handleAction(
                  context,
                  order,
                  OrderStatusActionType.openHistory,
                );
              },
            ),
          ],
        ),
      ),
    );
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
            afterSalesController: widget.afterSalesController,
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
        final heroConfig = OrderStatusHeroConfig.fromOrder(order);
        final stageLabel =
            'Tahap ${order.currentStage.number} dari ${ServiceOrderStage.allStages.length}';

        return FocusedPageScaffold(
          title: order.orderNumber,
          subtitle: order.serviceTitle,
          actions: [
            IconButton(
              onPressed: () => _openChat(
                context,
                targetLabel: order.providerName,
                isTechnician: false,
              ),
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
                  isTechnician: true,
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
          bottomBar: ServiceOrderStickyBar(
            order: order,
            onAction: (action) => _handleAction(context, order, action),
            onChatProvider: () => _openChat(
              context,
              targetLabel: order.providerName,
              isTechnician: false,
            ),
            onOpenWarrantyCenter: () =>
                Navigator.of(context).pushNamed(RouteNames.warranties),
          ),
          body: RefreshIndicator(
            onRefresh: _controller.hasRemoteSupport
                ? () => _controller.syncOrderDetailRemote(widget.orderId)
                : () async {},
            child: ListView(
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
              // Card 1: Unified Active Timeline (>) + Hairline Divider + Address & Schedule
              OrderTimelineAddressCard(
                activeStatusTitle: heroConfig.title,
                activeStatusDescription: heroConfig.nextStepHint,
                statusIcon: heroConfig.icon,
                statusTone: heroConfig.tone,
                stageLabel: stageLabel,
                headerExtraBadge: order.warrantyClaimId != null
                    ? const StatusBadge(
                        label: 'GARANSI — PEKERJAAN ULANG',
                        icon: PhosphorIconsFill.shieldCheck,
                        tone: StatusBadgeTone.info,
                        compact: true,
                      )
                    : null,
                statusExtraWidget:
                    ServiceOrderStatusExtras.hasExtras(order, heroConfig)
                    ? ServiceOrderStatusExtras(
                        order: order,
                        config: heroConfig,
                        onAction: (action) =>
                            _handleAction(context, order, action),
                      )
                    : null,
                onOpenFullTimeline: () =>
                    _openFullTimelineSheet(context, order),
                addressChild: ServiceOrderAddressSection(order: order),
              ),
              if (showWorker) ...[
                const SizedBox(height: AppSpacing.md),
                // Card 2: Assigned Worker
                AssignedWorkerCard(
                  order: order,
                  onChatWorker: () => _openChat(
                    context,
                    targetLabel: order.workerName ?? 'Teknisi',
                    isTechnician: true,
                  ),
                  onCallWorker: () => _showFeedback(
                    context,
                    'Menghubungi ${order.workerName ?? 'Teknisi'} (${order.workerPhone ?? '-'})',
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              // Card 3: Selected Service & Complaint
              ServiceSelectedDetailCard(
                order: order,
                onOpenSummary: () => _handleAction(
                  context,
                  order,
                  OrderStatusActionType.openSummary,
                ),
                onOpenFullReview:
                    order.mainStatus == ServiceOrderMainStatus.completed
                    ? () => Navigator.of(
                        context,
                      ).pushNamed(RouteNames.orderReview(order.id))
                    : null,
              ),
              if (order.diagnosis != null) ...[
                const SizedBox(height: AppSpacing.md),
                // Card 4: Diagnosis Summary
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
                // Card 5: Work Proof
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
              // Card 6: Payment Breakdown
              PaymentBreakdownCard(order: order),
            ],
          ),
          ),
        );
      },
    );
  }
}
