import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_glass.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../features/service_orders/models/service_order_enums.dart';
import '../../../features/service_orders/models/service_order_models.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_photo_preview_art.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/worker_order_transitions.dart';
import 'worker_card_financial_snapshot.dart';

/// Regular `05B` Service Order Card rendered in Worker mode (`WORK-02`).
class WorkerServiceOrderCard extends StatelessWidget {
  const WorkerServiceOrderCard({
    super.key,
    required this.order,
    required this.onOpenDetail,
    required this.onAccept,
    required this.onReject,
    required this.onStartTrip,
    required this.onArrive,
    required this.onChatCustomer,
    required this.onChatProvider,
    this.onStartDiagnosis,
    this.onOpenInPersonConsent,
    this.onStartExecution,
    this.onOpenFinishWork,
    this.onCloseVisit,
  });

  final ServiceOrderModel order;
  final VoidCallback onOpenDetail;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final VoidCallback onStartTrip;
  final VoidCallback onArrive;
  final VoidCallback onChatCustomer;
  final VoidCallback onChatProvider;
  final VoidCallback? onStartDiagnosis;
  final VoidCallback? onOpenInPersonConsent;
  final VoidCallback? onStartExecution;
  final VoidCallback? onOpenFinishWork;
  final VoidCallback? onCloseVisit;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final isDark = context.isDarkMode;
    final isToday = WorkerOrderTransitions.isTodaySchedule(order);
    final isTodayActive = isToday && !order.subStatus.isTerminal;
    final isOverdueAccepted =
        order.subStatus == ServiceOrderSubStatus.workerAccepted &&
        WorkerOrderTransitions.isOverdueSchedule(order);
    final warrantyClaimId = order.warrantyClaimId?.trim();
    final hasWarrantyBadge =
        warrantyClaimId != null && warrantyClaimId.isNotEmpty;
    final categoryLabel = _resolveCategoryLabel(order);
    final serviceModeLabel = order.serviceMode == 'WORKSHOP'
        ? 'Bengkel / Workshop'
        : 'Kunjungan ke Rumah';
    final customerDisplay = (order.customerName?.trim().isNotEmpty ?? false)
        ? order.customerName!.trim()
        : 'Pelanggan';
    final scheduleDateDisplay = isToday
        ? 'Hari Ini (${order.scheduledDateLabel})'
        : order.scheduledDateLabel;

    return Container(
      decoration: BoxDecoration(
        color: isTodayActive ? colors.skyLight : colors.surfaceCard,
        borderRadius: AppRadius.cardAll,
        border: Border.all(
          color: isTodayActive
              ? colors.primaryBright.withValues(alpha: 0.45)
              : colors.border,
          width: isTodayActive ? 1.5 : AppGlass.borderWidth,
        ),
        boxShadow: AppShadows.card(isDark),
      ),
      child: ClipRRect(
        borderRadius: AppRadius.cardAll,
        child: Padding(
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeaderBadges(
                context,
                isTodayActive: isTodayActive,
                isOverdueAccepted: isOverdueAccepted,
                hasWarrantyBadge: hasWarrantyBadge,
                warrantyClaimId: warrantyClaimId,
                categoryLabel: categoryLabel,
                serviceModeLabel: serviceModeLabel,
              ),
              const SizedBox(height: AppSpacing.sm),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 52,
                        height: 52,
                        child: ServioPhotoPreviewArt(
                          label:
                              order.serviceThumbnailLabel ?? order.serviceTitle,
                          kind: ServioPhotoArtKind.before,
                          height: 52,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              order.serviceTitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.h3.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${order.providerName} · Unit: ${order.brand}',
                              style: textTheme.caption.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Pelanggan: $customerDisplay',
                              style: textTheme.caption.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    order.issueDetails,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySecondary.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  if (order.symptoms.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        for (final sym in order.symptoms.take(3))
                          StatusBadge(
                            label: sym,
                            tone: StatusBadgeTone.warning,
                            compact: true,
                          ),
                      ],
                    ),
                  ],
                  if (order.attachmentNames.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    _buildComplaintThumbnails(context),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    '$scheduleDateDisplay · ${order.scheduledTimeLabel} · ${order.addressStreet}, ${order.cityLabel}',
                    style: textTheme.caption.copyWith(color: colors.textMuted),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  WorkerCardFinancialSnapshot(order: order),
                  const SizedBox(height: AppSpacing.sm),
                  Divider(height: 1, color: colors.border),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    order.subStatus.nextStepHint,
                    style: textTheme.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      TextButton.icon(
                        onPressed: onChatCustomer,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        icon: Icon(
                          PhosphorIconsRegular.chatCircleText,
                          size: 16,
                          color: colors.primaryBright,
                        ),
                        label: Text(
                          'Chat Pelanggan',
                          style: textTheme.caption.copyWith(
                            color: colors.primaryBright,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: onChatProvider,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        icon: Icon(
                          PhosphorIconsRegular.buildings,
                          size: 16,
                          color: colors.primaryBright,
                        ),
                        label: Text(
                          'Chat Provider',
                          style: textTheme.caption.copyWith(
                            color: colors.primaryBright,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  _buildActionButtons(),
                ],
              ),
        ),
      ),
    );
  }

  Widget _buildHeaderBadges(
    BuildContext context, {
    required bool isTodayActive,
    required bool isOverdueAccepted,
    required bool hasWarrantyBadge,
    required String? warrantyClaimId,
    required String categoryLabel,
    required String serviceModeLabel,
  }) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return SizedBox(
      width: double.infinity,
      child: Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusBadge(
                label: order.orderNumber,
                tone: StatusBadgeTone.neutral,
                compact: true,
              ),
              if (hasWarrantyBadge)
                StatusBadge(
                  label: 'GARANSI #${warrantyClaimId!.replaceFirst('#', '')}',
                  icon: PhosphorIconsFill.shieldCheck,
                  tone: StatusBadgeTone.success,
                  compact: true,
                ),
              if (categoryLabel.isNotEmpty)
                StatusBadge(
                  label: categoryLabel,
                  tone: StatusBadgeTone.primary,
                  compact: true,
                ),
              Text(
                serviceModeLabel,
                style: textTheme.microLabel.copyWith(color: colors.textMuted),
              ),
            ],
          ),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (isTodayActive)
                const StatusBadge(
                  label: 'Hari Ini',
                  tone: StatusBadgeTone.info,
                  compact: true,
                ),
              if (isOverdueAccepted)
                const StatusBadge(
                  label: 'Jadwal Terlewat',
                  icon: PhosphorIconsFill.warning,
                  tone: StatusBadgeTone.warning,
                  compact: true,
                ),
              if (order.delayMinutes != null && order.delayMinutes! > 0)
                StatusBadge(
                  label: '+${order.delayMinutes} mnt',
                  icon: PhosphorIconsFill.clockCountdown,
                  tone: StatusBadgeTone.warning,
                  compact: true,
                ),
              if (order.followUpDraft != null)
                const StatusBadge(
                  label: 'Draft Follow-Up',
                  icon: PhosphorIconsFill.arrowClockwise,
                  tone: StatusBadgeTone.info,
                  compact: true,
                ),
              StatusBadge(
                label: order.subStatus.labelId,
                tone: resolveSubStatusTone(order),
                compact: true,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildComplaintThumbnails(BuildContext context) {
    final overflow = order.attachmentNames.length - 3;
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final name in order.attachmentNames.take(3))
          Tooltip(
            message: name,
            child: InkWell(
              onTap: () => showComplaintPhotoLightbox(
                context,
                photoLabel: name,
              ),
              borderRadius: AppRadius.inputAll,
              child: SizedBox(
                width: 48,
                height: 48,
                child: ServioPhotoPreviewArt(
                  label: name,
                  kind: ServioPhotoArtKind.damage,
                  height: 48,
                ),
              ),
            ),
          ),
        if (overflow > 0)
          InkWell(
            onTap: () => showComplaintPhotoLightbox(
              context,
              photoLabel: order.attachmentNames[3],
            ),
            borderRadius: AppRadius.pillAll,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Center(
                widthFactor: 1,
                child: StatusBadge(
                  label: '+$overflow',
                  tone: StatusBadgeTone.neutral,
                  compact: true,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildActionButtons() {
    final sub = order.subStatus;
    final canCloseVisit =
        sub == ServiceOrderSubStatus.waitingWorkerCloseVisit ||
        (sub == ServiceOrderSubStatus.workFinished && order.isExecutionPaid);

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      children: [
        if (sub == ServiceOrderSubStatus.assignedPending) ...[
          ServioButton.workerHighContrast(
            label: 'Terima Tugas',
            icon: PhosphorIconsBold.check,
            workerTone: WorkerButtonTone.success,
            isExpanded: false,
            onPressed: onAccept,
          ),
          ServioButton.outline(
            label: 'Tolak',
            icon: PhosphorIconsRegular.x,
            isExpanded: false,
            onPressed: onReject,
          ),
        ] else if (sub == ServiceOrderSubStatus.workerAccepted &&
            !WorkerOrderTransitions.isFutureSchedule(order)) ...[
          ServioButton.workerHighContrast(
            label: 'Mulai Perjalanan',
            icon: PhosphorIconsBold.navigationArrow,
            isExpanded: false,
            onPressed: onStartTrip,
          ),
        ] else if (sub == ServiceOrderSubStatus.workerOtw) ...[
          ServioButton.workerHighContrast(
            label: 'Tiba di Lokasi',
            icon: PhosphorIconsBold.mapPin,
            workerTone: WorkerButtonTone.warning,
            isExpanded: false,
            onPressed: onArrive,
          ),
        ] else if (sub == ServiceOrderSubStatus.workerArrived ||
            sub == ServiceOrderSubStatus.diagnosing) ...[
          ServioButton.workerHighContrast(
            label: 'Mulai Pemeriksaan',
            icon: PhosphorIconsBold.wrench,
            workerTone: WorkerButtonTone.success,
            isExpanded: false,
            onPressed: onStartDiagnosis ?? onOpenDetail,
          ),
        ] else if (sub == ServiceOrderSubStatus.waitingCustomerConsent) ...[
          ServioButton.workerHighContrast(
            label: 'Persetujuan di Lokasi',
            icon: PhosphorIconsBold.handshake,
            workerTone: WorkerButtonTone.warning,
            isExpanded: false,
            onPressed: onOpenInPersonConsent ?? onOpenDetail,
          ),
        ] else if (sub == ServiceOrderSubStatus.priceApproved ||
            sub == ServiceOrderSubStatus.inPersonConsentRecorded) ...[
          ServioButton.workerHighContrast(
            label: 'Lanjutkan Pengerjaan',
            icon: PhosphorIconsBold.wrench,
            workerTone: WorkerButtonTone.success,
            isExpanded: false,
            onPressed: onStartExecution ?? onOpenDetail,
          ),
        ] else if (sub == ServiceOrderSubStatus.executing) ...[
          ServioButton.workerHighContrast(
            label: 'Selesai Pengerjaan',
            icon: PhosphorIconsBold.checkCircle,
            workerTone: WorkerButtonTone.success,
            isExpanded: false,
            onPressed: onOpenFinishWork ?? onOpenDetail,
          ),
        ] else if (canCloseVisit) ...[
          ServioButton.workerHighContrast(
            label: 'Akhiri Kunjungan',
            icon: PhosphorIconsBold.doorOpen,
            workerTone: WorkerButtonTone.success,
            isExpanded: false,
            onPressed: onCloseVisit ?? onOpenDetail,
          ),
        ],
        ServioButton.outline(
          label: 'Lihat Detail',
          icon: PhosphorIconsRegular.arrowRight,
          isExpanded: false,
          onPressed: onOpenDetail,
        ),
      ],
    );
  }

  /// Resolves the 6-variant semantic [StatusBadgeTone] matching Web `getSubStatusBadgeInfo`.
  static StatusBadgeTone resolveSubStatusTone(ServiceOrderModel order) {
    if (order.providerDecisionStatus.trim().toUpperCase() == 'REJECTED') {
      return StatusBadgeTone.error;
    }
    return switch (order.subStatus) {
      ServiceOrderSubStatus.diagnosisPending ||
      ServiceOrderSubStatus.executionPending ||
      ServiceOrderSubStatus.waitingCustomerConsent ||
      ServiceOrderSubStatus.cancelledSparepartUnavailable =>
        StatusBadgeTone.warning,
      ServiceOrderSubStatus.paymentOverdue ||
      ServiceOrderSubStatus.cancelledProviderRejected ||
      ServiceOrderSubStatus.cancelledBeforeOtw ||
      ServiceOrderSubStatus.cancelledDiagnosisUnpaid ||
      ServiceOrderSubStatus.cancelledRemoteTimeout ||
      ServiceOrderSubStatus.cancelledOperationalFailure =>
        StatusBadgeTone.error,
      ServiceOrderSubStatus.unassigned ||
      ServiceOrderSubStatus.cancelledPriceRejected => StatusBadgeTone.neutral,
      ServiceOrderSubStatus.assignedPending ||
      ServiceOrderSubStatus.rescheduleProposed ||
      ServiceOrderSubStatus.workerOtw ||
      ServiceOrderSubStatus.workerArrived ||
      ServiceOrderSubStatus.waitingWorkerCloseVisit ||
      ServiceOrderSubStatus.awaitingCustomerConfirmation =>
        StatusBadgeTone.info,
      ServiceOrderSubStatus.workerAccepted ||
      ServiceOrderSubStatus.diagnosing ||
      ServiceOrderSubStatus.executing ||
      ServiceOrderSubStatus.visitClosed => StatusBadgeTone.primary,
      ServiceOrderSubStatus.inPersonConsentRecorded ||
      ServiceOrderSubStatus.priceApproved ||
      ServiceOrderSubStatus.workFinished ||
      ServiceOrderSubStatus.completedNormal ||
      ServiceOrderSubStatus.autoCompleted72h => StatusBadgeTone.success,
    };
  }

  static String _resolveCategoryLabel(ServiceOrderModel order) {
    final cat = order.categoryName?.trim() ?? '';
    final sub = order.subcategoryName?.trim() ?? '';
    if (cat.isNotEmpty && sub.isNotEmpty) return '$cat / $sub';
    if (sub.isNotEmpty) return sub;
    if (cat.isNotEmpty) return cat;
    return '';
  }

  /// Opens a zoomable visual preview lightbox dialog for a complaint attachment.
  static void showComplaintPhotoLightbox(
    BuildContext context, {
    required String photoLabel,
  }) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: colors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.cardAll),
        title: Text(
          'Pratinjau Foto Keluhan',
          style: textTheme.h3.copyWith(color: colors.textPrimary),
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: AppRadius.cardAll,
                  child: InteractiveViewer(
                    minScale: 1.0,
                    maxScale: 3.0,
                    child: ServioPhotoPreviewArt(
                      label: photoLabel,
                      kind: ServioPhotoArtKind.damage,
                      badgeText: 'Foto Keluhan',
                      height: 200,
                      showFooterLabel: true,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Cubit atau geser untuk zoom · $photoLabel',
                  style: textTheme.microLabel.copyWith(color: colors.textMuted),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }
}
