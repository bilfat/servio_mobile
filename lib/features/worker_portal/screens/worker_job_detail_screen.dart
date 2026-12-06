import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../features/chat/controllers/chat_controller.dart';
import '../../../features/chat/models/chat_models.dart';
import '../../../features/chat/screens/chat_room_screen.dart';
import '../../../features/service_orders/models/service_order_enums.dart';
import '../../../features/service_orders/models/service_order_models.dart';
import '../../../features/service_orders/widgets/service_stage_banner.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/worker_portal_controller.dart';
import '../widgets/reject_assignment_sheet.dart';
import '../widgets/warranty_claim_detail_sheet.dart';
import '../widgets/worker_diagnosis_sheet.dart';
import '../widgets/worker_finish_work_sheet.dart';
import '../widgets/worker_in_person_consent_sheet.dart';
import '../widgets/worker_report_issue_sheet.dart';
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

  void _openProof(ServiceOrderModel order) {
    if (widget.onNavigateProof != null) {
      widget.onNavigateProof!(order.id);
      return;
    }
    Navigator.of(context).pushNamed(RouteNames.workerJobProof(order.id));
  }

  void _openChat(ServiceOrderModel order, {required bool isProvider}) {
    final convId = _chat.openOrCreateConversation(
      partnerId: isProvider ? order.providerId : 'cust-${order.id}',
      partnerName: isProvider ? order.providerName : 'Pelanggan ${order.orderNumber}',
      partnerRole: isProvider ? ChatPartnerRole.provider : ChatPartnerRole.customer,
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
    );
    if (reason == null || !mounted) return;
    _controller.rejectAssignment(order.id, reason: reason);
    FloatingToast.show(
      context,
      message: 'Tugas ${order.orderNumber} ditolak.',
      type: ToastType.info,
    );
  }

  Future<void> _handleDiagnosis(ServiceOrderModel order) async {
    if (order.subStatus == ServiceOrderSubStatus.workerArrived) {
      _controller.beginDiagnosis(order.id);
    }
    final payload = await WorkerDiagnosisSheet.show(context, order: order);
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
    _controller.reportPaymentIssue(
      order.id,
      issueKind: payload.issueKind,
      description: payload.description,
    );
    FloatingToast.show(
      context,
      message: 'Kendala ${payload.issueKind} dilaporkan ke Admin.',
      type: ToastType.warning,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final order = _controller.findJobById(widget.jobId);
        if (order == null) {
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
        final textTheme = context.servioText;
        final isLegacy = order.id.startsWith('SRV-') ||
            order.id.startsWith('SC-') ||
            order.id.startsWith('WRK-');

        return FocusedPageScaffold(
          title: 'Lembar Kerja ${order.orderNumber}',
          subtitle: order.serviceTitle,
          actions: [
            IconButton(
              onPressed: () => _openChat(order, isProvider: false),
              tooltip: 'Chat Pelanggan',
              icon: Icon(
                PhosphorIconsRegular.chatCircleText,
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
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  if (isLegacy)
                    const StatusBadge(
                      label: 'LEGACY WORKSPACE',
                      tone: StatusBadgeTone.warning,
                      compact: true,
                    ),
                  StatusBadge(
                    label: order.subStatus.labelId,
                    tone: StatusBadgeTone.primary,
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              ServiceStageBanner(order: order),
              const SizedBox(height: AppSpacing.md),
              WorkerStatusHeroPanel(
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
                  _controller.startTrip(order.id);
                  FloatingToast.show(
                    context,
                    message: 'Status OTW aktif.',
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
                onOpenMaterials: () => _openMaterials(order),
                onOpenProof: () => _openProof(order),
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  ServioButton.outline(
                    label: 'Chat Pelanggan',
                    icon: PhosphorIconsRegular.chatCircleText,
                    isExpanded: false,
                    onPressed: () => _openChat(order, isProvider: false),
                  ),
                  ServioButton.outline(
                    label: 'Chat Provider',
                    icon: PhosphorIconsRegular.buildings,
                    isExpanded: false,
                    onPressed: () => _openChat(order, isProvider: true),
                  ),
                  ServioButton.outline(
                    label: 'Stasiun Material',
                    icon: PhosphorIconsRegular.package,
                    isExpanded: false,
                    onPressed: () => _openMaterials(order),
                  ),
                  ServioButton.outline(
                    label: 'Alat Uji & TTD',
                    icon: PhosphorIconsRegular.gauge,
                    isExpanded: false,
                    onPressed: () => _openProof(order),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _InfoSectionCard(
                title: 'Alamat Pengerjaan & Jadwal',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${order.addressStreet}, ${order.cityLabel}',
                      style: textTheme.bodyPrimary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (order.addressNotes.isNotEmpty)
                      Text(
                        'Patokan: ${order.addressNotes}',
                        style: textTheme.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    Text(
                      'Jadwal: ${order.scheduledDateLabel} · ${order.scheduledTimeLabel}',
                      style: textTheme.caption.copyWith(
                        color: colors.primaryBright,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _InfoSectionCard(
                title: 'Keluhan & Foto Kerusakan Awal',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${order.brand} — ${order.issueDetails}',
                      style: textTheme.bodySecondary.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    if (order.attachmentNames.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          for (final photo in order.attachmentNames)
                            ActionChip(
                              avatar: Icon(
                                PhosphorIconsRegular.image,
                                size: 14,
                                color: colors.primaryBright,
                              ),
                              label: Text(photo),
                              onPressed: () =>
                                  WarrantyClaimDetailSheet.showPhotoLightbox(
                                    context,
                                    photo,
                                  ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (order.diagnosis != null) ...[
                const SizedBox(height: AppSpacing.md),
                _InfoSectionCard(
                  title: 'Ringkasan Pekerjaan Teknisi (v${order.diagnosis!.version})',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Temuan: ${order.diagnosis!.findings}',
                        style: textTheme.bodySecondary.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _SummaryMoneyRow(
                        label: 'Nilai Jasa Disetujui',
                        amount: order.workTotal,
                      ),
                      _SummaryMoneyRow(
                        label: 'Nilai Bahan & Sparepart',
                        amount: order.sparepartTotal,
                      ),
                      Divider(height: AppSpacing.md, color: colors.border),
                      _SummaryMoneyRow(
                        label: 'Total Nilai Pengerjaan',
                        amount: order.executionGrossTotal,
                        highlight: true,
                      ),
                    ],
                  ),
                ),
              ],
              if (order.proof != null) ...[
                const SizedBox(height: AppSpacing.md),
                _InfoSectionCard(
                  title: 'Bukti Hasil Pekerjaan & Pengujian',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.proof!.summary,
                        style: textTheme.bodySecondary.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Foto Before (${order.proof!.beforeLabels.length}) · Foto After (${order.proof!.afterLabels.length})',
                        style: textTheme.caption.copyWith(color: colors.success),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _InfoSectionCard extends StatelessWidget {
  const _InfoSectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: textTheme.h3.copyWith(color: colors.textPrimary)),
          const SizedBox(height: AppSpacing.xs),
          child,
        ],
      ),
    );
  }
}

class _SummaryMoneyRow extends StatelessWidget {
  const _SummaryMoneyRow({
    required this.label,
    required this.amount,
    this.highlight = false,
  });

  final String label;
  final int amount;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: (highlight ? textTheme.h3 : textTheme.caption).copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            CurrencyFormatter.formatIdr(amount),
            style: AppTypography.tabularStyle(
              (highlight ? textTheme.h3 : textTheme.caption).copyWith(
                color: highlight ? colors.primaryBright : colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
