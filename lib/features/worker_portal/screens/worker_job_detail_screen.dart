import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../features/chat/controllers/chat_controller.dart';
import '../../../features/chat/models/chat_models.dart';
import '../../../features/chat/screens/chat_room_screen.dart';
import '../../../features/service_orders/models/service_order_enums.dart';
import '../../../features/service_orders/models/service_order_models.dart';
import '../../../features/service_orders/widgets/service_stage_banner.dart';
import '../../../features/service_orders/widgets/service_timeline_card.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/worker_portal_controller.dart';
import '../models/worker_portal_models.dart';
import '../widgets/complete_warranty_rework_sheet.dart';
import '../widgets/reject_assignment_sheet.dart';
import '../widgets/worker_activity_history_sheet.dart';
import '../widgets/worker_diagnosis_sheet.dart';
import '../widgets/worker_finish_work_sheet.dart';
import '../widgets/worker_follow_up_draft_sheet.dart';
import '../widgets/worker_in_person_consent_sheet.dart';
import '../widgets/worker_job_detail_cards.dart';
import '../widgets/worker_job_execution_cards.dart';
import '../widgets/worker_order_summary_sheet.dart';
import '../widgets/worker_report_issue_sheet.dart';
import '../widgets/worker_rework_detail_view.dart';
import '../widgets/worker_status_hero_panel.dart';

/// Focused Worker Job Execution Detail Screen (`WORK-03`, `/worker/jobs/:jobId`).
class WorkerJobDetailScreen extends StatefulWidget {
  const WorkerJobDetailScreen({
    super.key,
    required this.jobId,
    this.controller,
    this.chatController,
    this.onNavigateMaterials,
    this.onNavigateProof,
  });

  final String jobId;
  final WorkerPortalController? controller;
  final ChatController? chatController;
  final ValueChanged<String>? onNavigateMaterials;
  final ValueChanged<String>? onNavigateProof;

  @override
  State<WorkerJobDetailScreen> createState() => _WorkerJobDetailScreenState();
}

class _WorkerJobDetailScreenState extends State<WorkerJobDetailScreen> {
  WorkerPortalController? _ownedController;
  ChatController? _ownedChatController;

  WorkerPortalController get _controller =>
      widget.controller ?? (_ownedController ??= WorkerPortalController());

  ChatController get _chat =>
      widget.chatController ?? (_ownedChatController ??= ChatController.forWorker());

  @override
  void dispose() {
    _ownedController?.dispose();
    _ownedChatController?.dispose();
    super.dispose();
  }

  void _openMaterials(ServiceOrderModel order) {
    if (widget.onNavigateMaterials != null) {
      widget.onNavigateMaterials!(order.id);
      return;
    }
    Navigator.of(context).pushNamed(RouteNames.workerJobMaterials(order.id));
  }

  void _openReworkChat(WorkerWarrantyReworkModel rework) {
    final convId = _chat.openOrCreateConversation(
      partnerId: 'cust-${rework.sourceOrderId}',
      partnerName: rework.customerName,
      partnerRole: ChatPartnerRole.customer,
      organizationName: rework.cityLabel,
      context: ChatContextPayload(
        type: ChatContextType.orderJasa,
        targetId: rework.id,
        title: 'Garansi ${rework.caseNumber}',
        subtitle: rework.serviceTitle,
        targetRoute: RouteNames.workerJobDetail(rework.id),
        statusLabel: rework.status.labelId,
      ),
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatRoomScreen(
          conversationId: convId,
          controller: _chat,
          isWorkerMode: true,
        ),
      ),
    );
  }

  Future<void> _handleCompleteRework(WorkerWarrantyReworkModel rework) async {
    final payload = await CompleteWarrantyReworkSheet.show(
      context,
      caseNumber: rework.caseNumber,
      serviceTitle: rework.serviceTitle,
      customerName: rework.customerName,
    );
    if (payload == null || !mounted) return;
    _controller.completeRework(
      rework.id,
      completionPhoto: payload.photo,
      completionNote: payload.note,
    );
    FloatingToast.show(
      context,
      message: 'Perbaikan garansi ${rework.caseNumber} selesai (Rp 0).',
      type: ToastType.success,
    );
  }

  void _openChat(ServiceOrderModel order, {required bool isProvider}) {
    final convId = _chat.openOrCreateConversation(
      partnerId: isProvider ? order.providerId : 'cust-${order.id}',
      partnerName: isProvider
          ? order.providerName
          : (order.customerName ?? 'Pelanggan ${order.orderNumber}'),
      partnerRole:
          isProvider ? ChatPartnerRole.provider : ChatPartnerRole.customer,
      organizationName: isProvider ? 'Bengkel Induk' : order.cityLabel,
      context: ChatContextPayload(
        type: ChatContextType.orderJasa,
        targetId: order.id,
        title: 'Order Jasa ${order.orderNumber}',
        subtitle: order.serviceTitle,
        targetRoute: RouteNames.workerJobDetail(order.id),
        statusLabel: order.subStatus.labelId,
      ),
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatRoomScreen(
          conversationId: convId,
          controller: _chat,
          isWorkerMode: true,
        ),
      ),
    );
  }

  Future<void> _handleReject(ServiceOrderModel order) async {
    final reason = await RejectAssignmentSheet.show(
      context,
      orderNumber: order.orderNumber,
      serviceTitle: order.serviceTitle,
      responseDeadlineLabel: order.responseDeadlineLabel,
    );
    if (reason == null || !mounted) return;
    _controller.rejectAssignment(order.id, reason: reason);
    FloatingToast.show(
      context,
      message: 'Penugasan ${order.orderNumber} ditolak.',
      type: ToastType.info,
    );
  }

  Future<void> _handleDiagnosis(ServiceOrderModel order) async {
    if (order.subStatus == ServiceOrderSubStatus.workerArrived) {
      _controller.beginDiagnosis(order.id);
    }
    final latestOrder = _controller.findJobById(order.id) ?? order;
    final payload = await WorkerDiagnosisSheet.show(context, order: latestOrder);
    if (payload == null || !mounted) return;
    _controller.submitDiagnosis(
      order.id,
      findings: payload.findings,
      rootCause: payload.rootCause,
      recommendedActions: payload.recommendedActions,
      damagePhotoLabels: payload.damagePhotos,
      workItems: payload.workItems,
      spareparts: payload.spareparts,
      inPersonApproved: payload.inPersonApproved,
    );
    FloatingToast.show(
      context,
      message: payload.inPersonApproved
          ? 'Diagnosis & persetujuan di lokasi tercatat. Pengerjaan dimulai!'
          : 'Rincian diagnosa & harga dikirim ke HP pelanggan.',
      type: ToastType.success,
    );
  }

  Future<void> _handleInPersonConsent(ServiceOrderModel order) async {
    final notes = await WorkerInPersonConsentSheet.show(context, order: order);
    if (notes == null || !mounted) return;
    _controller.recordInPersonConsent(order.id, notes: notes);
    FloatingToast.show(
      context,
      message: 'Persetujuan lisan tercatat. Pengerjaan fisik dimulai!',
      type: ToastType.success,
    );
  }

  Future<void> _handleFinishWork(ServiceOrderModel order) async {
    final payload = await WorkerFinishWorkSheet.show(context, order: order);
    if (payload == null || !mounted) return;
    _controller.finishExecution(
      order.id,
      beforePhotos: payload.beforePhotos,
      afterPhotos: payload.afterPhotos,
      workSummary: payload.workSummary,
      testResults: payload.testResults,
      notes: payload.notes,
      voltage: payload.voltage,
      currentAmpere: payload.currentAmpere,
      freonPsi: payload.freonPsi,
      outputTemp: payload.outputTemp,
    );
    FloatingToast.show(
      context,
      message: 'Bukti pengerjaan Before–After tersimpan.',
      type: ToastType.success,
    );
  }

  Future<void> _handleReportIssue(ServiceOrderModel order) async {
    final payload = await WorkerReportIssueSheet.show(
      context,
      orderNumber: order.orderNumber,
    );
    if (payload == null || !mounted) return;
    final isPaymentStage =
        order.subStatus == ServiceOrderSubStatus.executionPending ||
        order.subStatus == ServiceOrderSubStatus.paymentOverdue ||
        order.subStatus == ServiceOrderSubStatus.workFinished;
    final recorded = isPaymentStage
        ? _controller.reportPaymentIssue(
                order.id,
                issueKind: payload.issueKind,
                description: payload.description,
              ) !=
              null
        : _controller.reportGeneralFieldIssue(
            order.id,
            issueKind: payload.issueKind,
            description: payload.description,
          );
    if (!recorded) return;
    FloatingToast.show(
      context,
      message: 'Kendala ${payload.issueKind} dicatat & dilaporkan ke Admin.',
      type: ToastType.warning,
    );
  }

  Future<void> _handleFollowUpDraft(ServiceOrderModel order) async {
    final draft = order.followUpDraft;
    if (draft == null) return;
    final confirmed = await WorkerFollowUpDraftSheet.show(
      context,
      order: order,
      draft: draft,
    );
    if (confirmed == null || !mounted) return;
    _controller.confirmFollowUpDraft(
      order.id,
      dateLabel: confirmed.dateLabel,
      timeSlot: confirmed.timeSlot,
    );
    FloatingToast.show(
      context,
      message:
          'Jadwal lanjutan Rp 0 dibuat untuk ${confirmed.dateLabel} (${confirmed.timeSlot}).',
      type: ToastType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final order = _controller.findJobById(widget.jobId);
        if (order == null) {
          final rework = _controller.findReworkById(widget.jobId);
          if (rework != null) {
            return WorkerReworkDetailView(
              rework: rework,
              onAdvanceStatus: () {
                final updated = _controller.advanceRework(rework.id);
                if (updated == null) return;
                FloatingToast.show(
                  context,
                  message: 'Status ${rework.caseNumber} diperbarui.',
                  type: ToastType.success,
                );
              },
              onOpenCompleteModal: () => _handleCompleteRework(rework),
              onChatCustomer: () => _openReworkChat(rework),
            );
          }
          return FocusedPageScaffold(
            title: 'Detail Pekerjaan',
            body: Center(
              child: EmptyStateView(
                title: 'Tugas Teknisi Tidak Ditemukan',
                message: 'Order ${widget.jobId} tidak tersedia pada daftar aktif.',
                icon: PhosphorIconsRegular.clipboardText,
              ),
            ),
          );
        }

        final colors = context.servioColors;
        final isCancelledOrRejected =
            order.mainStatus == ServiceOrderMainStatus.cancelled ||
            order.assignmentStatus == 'REJECTED';
        final activeFieldIssue = _controller.fieldIssueForJob(order.id);

        return FocusedPageScaffold(
          title: 'Lembar Kerja ${order.orderNumber}',
          subtitle: order.serviceTitle,
          actions: [
            IconButton(
              key: const Key('worker_header_report_issue_button'),
              onPressed: () => _handleReportIssue(order),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              tooltip: 'Laporkan Kendala',
              icon: Icon(
                PhosphorIconsRegular.warningCircle,
                color: colors.warning,
              ),
            ),
            IconButton(
              onPressed: () => _openChat(order, isProvider: false),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              tooltip: 'Chat Pelanggan',
              icon: Icon(
                PhosphorIconsRegular.chatCircleText,
                color: colors.primaryBright,
              ),
            ),
          ],
          bottomBar: WorkerJobStickyFooter(
            order: order,
            onAccept: () {
              _controller.acceptAssignment(order.id);
              FloatingToast.show(
                context,
                message: 'Penugasan diterima.',
                type: ToastType.success,
              );
            },
            onReject: () => _handleReject(order),
            onStartTrip: () {
              final started = _controller.startTrip(order.id);
              if (started == null) return;
              FloatingToast.show(
                context,
                message: 'Perjalanan ke lokasi dimulai.',
                type: ToastType.success,
              );
            },
            onArrive: () {
              _controller.arriveAtLocation(order.id);
              FloatingToast.show(
                context,
                message: 'Tiba di lokasi tercatat.',
                type: ToastType.success,
              );
            },
            onOpenDiagnosis: () => _handleDiagnosis(order),
            onOpenInPersonConsent: () => _handleInPersonConsent(order),
            onStartExecution: () {
              _controller.startExecution(order.id);
              FloatingToast.show(
                context,
                message: 'Pengerjaan fisik dimulai.',
                type: ToastType.success,
              );
            },
            onOpenFinishWork: () => _handleFinishWork(order),
            onCloseVisit: () {
              _controller.closeVisit(order.id);
              FloatingToast.show(
                context,
                message: 'Kunjungan ditutup. Menunggu konfirmasi pelanggan.',
                type: ToastType.success,
              );
            },
            onReportIssue: () => _handleReportIssue(order),
            onOpenFollowUpDraft: () => _handleFollowUpDraft(order),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              StatusBadge(
                label: order.subStatus.labelId,
                tone: isCancelledOrRejected
                    ? StatusBadgeTone.error
                    : StatusBadgeTone.primary,
                compact: true,
              ),
              const SizedBox(height: AppSpacing.sm),
              ServiceStageBanner(order: order, isWorkerMode: true),
              if (activeFieldIssue != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Container(
                  key: const Key('worker_active_field_issue_banner'),
                  padding: AppSpacing.cardPadding,
                  decoration: BoxDecoration(
                    color: colors.warningSubtle,
                    borderRadius: AppRadius.inputAll,
                    border: Border.all(
                      color: colors.warning.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    'Kendala Lapangan Aktif (${activeFieldIssue.reportedAtLabel}): '
                    '${activeFieldIssue.issueKind} — ${activeFieldIssue.description}',
                    style: context.servioText.caption.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              WorkerStatusHeroPanel(
                order: order,
                onOpenMaterials: () => _openMaterials(order),
                onOpenSummaryModal: () =>
                    WorkerOrderSummarySheet.show(context, order: order),
                onOpenActivityHistoryModal: () =>
                    WorkerActivityHistorySheet.show(context, order: order),
                onOpenFollowUpDraft: () => _handleFollowUpDraft(order),
              ),
              if (isCancelledOrRejected) ...[
                const SizedBox(height: AppSpacing.md),
                WorkerCancelledRefundCard(order: order),
              ],
              if (order.followUpDraft != null) ...[
                const SizedBox(height: AppSpacing.md),
                WorkerFollowUpOfferCard(
                  onOpenFollowUp: () => _handleFollowUpDraft(order),
                ),
              ],
              if (order.workerName != null &&
                  order.workerName!.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                WorkerAssignedProfileCard(order: order),
              ],
              const SizedBox(height: AppSpacing.md),
              WorkerCustomerLocationCard(order: order),
              const SizedBox(height: AppSpacing.md),
              WorkerServiceWarrantyComplaintCard(order: order),
              if (order.diagnosis != null) ...[
                const SizedBox(height: AppSpacing.md),
                WorkerDiagnosisDetailCard(
                  order: order,
                  diagnosis: order.diagnosis!,
                ),
              ],
              if (order.proof != null) ...[
                const SizedBox(height: AppSpacing.md),
                WorkerExecutionProofCard(proof: order.proof!),
              ],
              const SizedBox(height: AppSpacing.md),
              WorkerFinancialSummaryCard(order: order),
              const SizedBox(height: AppSpacing.md),
              ServiceTimelineCard(
                order: order,
                onOpenHistory: () =>
                    WorkerActivityHistorySheet.show(context, order: order),
              ),
            ],
          ),
        );
      },
    );
  }
}
