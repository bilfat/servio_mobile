import 'dart:async';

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
import '../models/worker_portal_enums.dart';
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
import '../widgets/worker_report_delay_sheet.dart';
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
  });

  final String jobId;
  final WorkerPortalController? controller;
  final ChatController? chatController;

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

  void _showControllerError(String fallback) {
    if (!mounted) return;
    FloatingToast.show(
      context,
      message: _controller.actionErrorMessage ?? fallback,
      type: ToastType.error,
    );
  }

  Future<String?> _uploadWorkerPhoto(
    List<int> bytes,
    String fileName,
    String purpose,
  ) {
    return _controller.uploadMedia(
      fileBytes: bytes,
      fileName: fileName,
      purpose: purpose,
    );
  }

  Future<void> _openReworkChat(WorkerWarrantyReworkModel rework) async {
    final partnerId = (rework.customerId ?? rework.sourceOrderId).trim();
    if (partnerId.isEmpty) {
      FloatingToast.show(
        context,
        message: 'ID kontak pelanggan belum tersedia.',
        type: ToastType.warning,
      );
      return;
    }
    final convId = await _chat.openOrCreateConversationRemote(
      partnerId: partnerId,
      partnerName: rework.customerName,
      partnerRole: ChatPartnerRole.customer,
      context: ChatContextPayload(
        type: ChatContextType.warrantyJasa,
        targetId: rework.id,
        title: 'Garansi ${rework.caseNumber}',
        subtitle: rework.serviceTitle,
        targetRoute: RouteNames.workerJobDetail(rework.id),
        statusLabel: rework.status.labelId,
      ),
    );
    if (!mounted) return;
    if (convId == null || convId.isEmpty) {
      FloatingToast.show(
        context,
        message: _chat.syncError ?? 'Gagal membuka ruang chat.',
        type: ToastType.error,
      );
      return;
    }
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

  Future<void> _handleAdvanceRework(WorkerWarrantyReworkModel rework) async {
    final action = switch (rework.status) {
      WorkerReworkStatus.assigned => 'accept',
      WorkerReworkStatus.accepted => 'otw',
      WorkerReworkStatus.otw => 'start-work',
      WorkerReworkStatus.inProgress || WorkerReworkStatus.done => null,
    };
    if (action == null) return;
    final updated = await _controller.performWarrantyActionAsync(
      rework.id,
      action: action,
    );
    if (!mounted) return;
    if (updated == null) {
      _showControllerError('Gagal memperbarui status tugas garansi.');
      return;
    }
    FloatingToast.show(
      context,
      message: 'Status ${rework.caseNumber} diperbarui.',
      type: ToastType.success,
    );
  }

  Future<void> _handleCompleteRework(WorkerWarrantyReworkModel rework) async {
    final payload = await CompleteWarrantyReworkSheet.show(
      context,
      caseNumber: rework.caseNumber,
      serviceTitle: rework.serviceTitle,
      customerName: rework.customerName,
      onUploadPhoto: _uploadWorkerPhoto,
    );
    if (payload == null || !mounted) return;
    final updated = await _controller.performWarrantyActionAsync(
      rework.id,
      action: 'complete',
      completionEvidence: payload.photo,
      notes: payload.note,
    );
    if (!mounted) return;
    if (updated == null) {
      _showControllerError('Gagal menyelesaikan perbaikan garansi.');
      return;
    }
    FloatingToast.show(
      context,
      message: 'Perbaikan garansi ${rework.caseNumber} selesai (Rp 0).',
      type: ToastType.success,
    );
  }

  Future<void> _openChat(
    ServiceOrderModel order, {
    required bool isProvider,
  }) async {
    final partnerId = isProvider
        ? (order.providerOwnerUserId ?? order.providerId).trim()
        : (order.customerId ?? order.id).trim();
    if (partnerId.isEmpty) {
      FloatingToast.show(
        context,
        message: 'ID kontak chat belum tersedia.',
        type: ToastType.warning,
      );
      return;
    }
    final convId = await _chat.openOrCreateConversationRemote(
      partnerId: partnerId,
      partnerName: isProvider
          ? order.providerName
          : (order.customerName ?? 'Pelanggan ${order.orderNumber}'),
      partnerRole:
          isProvider ? ChatPartnerRole.provider : ChatPartnerRole.customer,
      organizationId: isProvider ? order.providerId : null,
      context: ChatContextPayload(
        type: ChatContextType.orderJasa,
        targetId: order.id,
        title: 'Order Jasa ${order.orderNumber}',
        subtitle: order.serviceTitle,
        targetRoute: RouteNames.workerJobDetail(order.id),
        statusLabel: order.subStatus.labelId,
      ),
    );
    if (!mounted) return;
    if (convId == null || convId.isEmpty) {
      FloatingToast.show(
        context,
        message: _chat.syncError ?? 'Gagal membuka ruang chat.',
        type: ToastType.error,
      );
      return;
    }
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

  Future<void> _handleAccept(ServiceOrderModel order) async {
    final accepted = await _controller.respondAssignmentAsync(
      order.id,
      decision: 'ACCEPT',
    );
    if (!mounted) return;
    if (accepted == null) {
      _showControllerError('Gagal menerima penugasan.');
      return;
    }
    FloatingToast.show(
      context,
      message: 'Penugasan diterima.',
      type: ToastType.success,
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
    final rejected = await _controller.respondAssignmentAsync(
      order.id,
      decision: 'REJECT',
      reason: reason,
    );
    if (!mounted) return;
    if (rejected == null) {
      _showControllerError('Gagal menolak penugasan.');
      return;
    }
    FloatingToast.show(
      context,
      message: 'Penugasan ${order.orderNumber} ditolak.',
      type: ToastType.info,
    );
  }

  Future<void> _handleVisitAction(
    ServiceOrderModel order, {
    required String action,
    required String successMessage,
  }) async {
    final updated = await _controller.triggerVisitActionAsync(
      order.id,
      action: action,
    );
    if (!mounted) return;
    if (updated == null) {
      _showControllerError('Gagal memperbarui progres kunjungan.');
      return;
    }
    FloatingToast.show(
      context,
      message: successMessage,
      type: ToastType.success,
    );
  }

  Future<void> _handleDiagnosis(ServiceOrderModel order) async {
    if (order.subStatus == ServiceOrderSubStatus.workerArrived) {
      final started = await _controller.triggerVisitActionAsync(
        order.id,
        action: 'START_DIAGNOSIS',
      );
      if (!mounted) return;
      if (started == null) {
        _showControllerError('Gagal memulai pemeriksaan unit.');
        return;
      }
    }
    final latestOrder = _controller.findJobById(order.id) ?? order;
    final payload = await WorkerDiagnosisSheet.show(
      context,
      order: latestOrder,
      onUploadPhoto: _uploadWorkerPhoto,
    );
    if (payload == null || !mounted) return;
    final diagPayload = WorkerPortalRemoteSync.buildDiagnosisRequestPayload(
      findings: payload.findings,
      rootCause: payload.rootCause,
      recommendedActions: payload.recommendedActions,
      damagePhotos: payload.damagePhotos,
      workItems: payload.workItems,
      spareparts: payload.spareparts,
      inPersonApproved: payload.inPersonApproved,
    );
    var updated = await _controller.submitDiagnosisAsync(
      order.id,
      payload: diagPayload,
    );
    if (!mounted) return;
    if (updated == null) {
      _showControllerError('Gagal mengirim hasil diagnosis.');
      return;
    }
    if (payload.inPersonApproved &&
        updated.subStatus == ServiceOrderSubStatus.waitingCustomerConsent) {
      updated = await _controller.recordInPersonConsentAsync(
        order.id,
        decision: 'APPROVED',
      );
      if (!mounted) return;
      if (updated == null) {
        _showControllerError('Gagal mencatat persetujuan di lokasi.');
        return;
      }
      if (updated.subStatus ==
          ServiceOrderSubStatus.inPersonConsentRecorded) {
        updated = await _controller.triggerVisitActionAsync(
          order.id,
          action: 'START_EXECUTION',
        );
        if (!mounted) return;
        if (updated == null) {
          _showControllerError(
            'Gagal memulai pengerjaan setelah persetujuan.',
          );
          return;
        }
      }
    }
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
    var updated = await _controller.recordInPersonConsentAsync(
      order.id,
      decision: 'APPROVED',
      notes: notes,
    );
    if (!mounted) return;
    if (updated == null) {
      _showControllerError('Gagal mencatat persetujuan di lokasi.');
      return;
    }
    if (updated.subStatus == ServiceOrderSubStatus.inPersonConsentRecorded) {
      updated = await _controller.triggerVisitActionAsync(
        order.id,
        action: 'START_EXECUTION',
      );
      if (!mounted) return;
      if (updated == null) {
        _showControllerError('Gagal memulai pengerjaan setelah persetujuan.');
        return;
      }
    }
    FloatingToast.show(
      context,
      message: 'Persetujuan lisan tercatat. Pengerjaan fisik dimulai!',
      type: ToastType.success,
    );
  }

  Future<void> _handleFinishWork(ServiceOrderModel order) async {
    final payload = await WorkerFinishWorkSheet.show(
      context,
      order: order,
      onUploadPhoto: _uploadWorkerPhoto,
    );
    if (payload == null || !mounted) return;
    final finishPayload = WorkerPortalRemoteSync.buildExecutionRequestPayload(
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
    final updated = await _controller.finishExecutionAsync(
      order.id,
      payload: finishPayload,
    );
    if (!mounted) return;
    if (updated == null) {
      _showControllerError('Gagal mengirim bukti penyelesaian pekerjaan.');
      return;
    }
    FloatingToast.show(
      context,
      message: 'Bukti pengerjaan Before–After tersimpan.',
      type: ToastType.success,
    );
  }

  Future<void> _handleCloseVisit(ServiceOrderModel order) async {
    final closed = await _controller.closeVisitAsync(order.id);
    if (!mounted) return;
    if (closed == null) {
      _showControllerError('Gagal menutup kunjungan.');
      return;
    }
    FloatingToast.show(
      context,
      message: 'Kunjungan ditutup. Menunggu konfirmasi pelanggan.',
      type: ToastType.success,
    );
  }

  Future<void> _handleReportIssue(ServiceOrderModel order) async {
    final payload = await WorkerReportIssueSheet.show(
      context,
      orderNumber: order.orderNumber,
    );
    if (payload == null || !mounted) return;
    final recorded = await _controller.submitPaymentIssueAsync(
      order.id,
      issueKind: payload.issueKind,
      description: payload.description,
    );
    if (!mounted) return;
    if (!recorded) {
      _showControllerError('Gagal melaporkan kendala lapangan.');
      return;
    }
    FloatingToast.show(
      context,
      message: 'Kendala ${payload.issueKind} dicatat & dilaporkan ke Admin.',
      type: ToastType.warning,
    );
  }

  Future<void> _handleReportDelay(ServiceOrderModel order) async {
    final payload = await WorkerReportDelaySheet.show(
      context,
      orderNumber: order.orderNumber,
      initialDelayMinutes: order.delayMinutes,
      initialReason: order.delayReason,
    );
    if (payload == null || !mounted) return;
    final updated = await _controller.submitTripDelayAsync(
      order.id,
      delayMinutes: payload.delayMinutes,
      reason: payload.reason,
    );
    if (!mounted) return;
    if (updated == null) {
      _showControllerError('Gagal melaporkan keterlambatan perjalanan.');
      return;
    }
    FloatingToast.show(
      context,
      message:
          'Info keterlambatan (+${payload.delayMinutes} menit) dikirim ke pelanggan & mitra.',
      type: ToastType.warning,
    );
  }

  Future<void> _handleFollowUpDraft(ServiceOrderModel order) async {
    final proposal = await WorkerFollowUpDraftSheet.show(
      context,
      order: order,
      draft: order.followUpDraft,
      onChatCustomer: () => unawaited(_openChat(order, isProvider: false)),
    );
    if (proposal == null || !mounted) return;
    final draft = await _controller.proposeFollowUpDraftAsync(
      order.id,
      payload: proposal.toPayload(
        diagnosisSummary: order.diagnosis?.findings,
      ),
    );
    if (!mounted) return;
    if (draft == null) {
      _showControllerError('Gagal mengirim draft kunjungan lanjutan.');
      return;
    }
    FloatingToast.show(
      context,
      message:
          'Draft follow-up Rp 0 (${proposal.recommendedDate} · ${proposal.recommendedSlot}) dikirim ke pelanggan.',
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
              onAdvanceStatus: () => unawaited(_handleAdvanceRework(rework)),
              onOpenCompleteModal: () => _handleCompleteRework(rework),
              onChatCustomer: () => unawaited(_openReworkChat(rework)),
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
            onAccept: () => unawaited(_handleAccept(order)),
            onReject: () => _handleReject(order),
            onStartTrip: () => unawaited(
              _handleVisitAction(
                order,
                action: 'OTW',
                successMessage: 'Perjalanan ke lokasi dimulai.',
              ),
            ),
            onArrive: () => unawaited(
              _handleVisitAction(
                order,
                action: 'ARRIVED',
                successMessage: 'Tiba di lokasi tercatat.',
              ),
            ),
            onOpenDiagnosis: () => _handleDiagnosis(order),
            onOpenInPersonConsent: () => _handleInPersonConsent(order),
            onStartExecution: () => unawaited(
              _handleVisitAction(
                order,
                action: 'START_EXECUTION',
                successMessage: 'Pengerjaan fisik dimulai.',
              ),
            ),
            onOpenFinishWork: () => _handleFinishWork(order),
            onCloseVisit: () => unawaited(_handleCloseVisit(order)),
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
                  draft: order.followUpDraft,
                ),
              ],
              if (order.workerName != null &&
                  order.workerName!.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                WorkerAssignedProfileCard(order: order),
              ],
              const SizedBox(height: AppSpacing.md),
              WorkerCustomerLocationCard(
                order: order,
                onReportDelay: () => _handleReportDelay(order),
              ),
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
