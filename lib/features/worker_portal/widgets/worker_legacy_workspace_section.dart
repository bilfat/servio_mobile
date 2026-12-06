import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../service_orders/models/service_order_enums.dart';
import '../../service_orders/models/service_order_models.dart';
import '../controllers/worker_portal_controller.dart';
import 'worker_legacy_decision_sheet.dart';

/// Integrated Legacy Decision Workspace section (`SRV-*` / `SC-*` / `WRK-*`).
class WorkerLegacyWorkspaceSection extends StatefulWidget {
  const WorkerLegacyWorkspaceSection({
    super.key,
    required this.order,
    required this.controller,
    this.initiallyExpanded = false,
  });

  final ServiceOrderModel order;
  final WorkerPortalController controller;
  final bool initiallyExpanded;

  @override
  State<WorkerLegacyWorkspaceSection> createState() =>
      _WorkerLegacyWorkspaceSectionState();
}

class _WorkerLegacyWorkspaceSectionState
    extends State<WorkerLegacyWorkspaceSection> {
  static const List<({String label, int stepNo})> _masterSteps = [
    (label: 'Ditugaskan', stepNo: 1),
    (label: 'Berangkat', stepNo: 2),
    (label: 'Tiba', stepNo: 3),
    (label: 'Diagnosa', stepNo: 4),
    (label: 'Biaya / Part', stepNo: 5),
    (label: 'Persetujuan', stepNo: 6),
    (label: 'Pembayaran', stepNo: 7),
    (label: 'Eksekusi', stepNo: 8),
    (label: 'Bukti', stepNo: 9),
    (label: 'Selesai', stepNo: 10),
  ];

  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  int _resolveActiveStepIdx(ServiceOrderModel order) {
    if (order.mainStatus == ServiceOrderMainStatus.completed) return 9;
    return switch (order.subStatus) {
      ServiceOrderSubStatus.assignedPending ||
      ServiceOrderSubStatus.workerAccepted => 0,
      ServiceOrderSubStatus.workerOtw => 1,
      ServiceOrderSubStatus.workerArrived => 2,
      ServiceOrderSubStatus.diagnosing => 3,
      ServiceOrderSubStatus.waitingCustomerConsent => 5,
      ServiceOrderSubStatus.executionPending ||
      ServiceOrderSubStatus.paymentOverdue => 6,
      ServiceOrderSubStatus.priceApproved ||
      ServiceOrderSubStatus.inPersonConsentRecorded ||
      ServiceOrderSubStatus.executing => 7,
      ServiceOrderSubStatus.workFinished ||
      ServiceOrderSubStatus.waitingWorkerCloseVisit ||
      ServiceOrderSubStatus.visitClosed ||
      ServiceOrderSubStatus.awaitingCustomerConfirmation => 8,
      _ => 0,
    };
  }

  Future<void> _openDelayModal() async {
    int selectedMinutes = 15;
    final confirmed = await ServioBottomSheet.show<int>(
      context,
      title: 'Info Keterlambatan Perjalanan',
      subtitle: 'Kirim estimasi tambahan waktu kepada pelanggan',
      child: StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final mins in const [15, 30, 45])
                    ChoiceChip(
                      label: Text('+$mins Menit'),
                      selected: selectedMinutes == mins,
                      onSelected: (_) =>
                          setSheetState(() => selectedMinutes = mins),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              ServioButton.primary(
                label: 'Kirim Info Keterlambatan',
                onPressed: () => Navigator.of(sheetCtx).pop(selectedMinutes),
              ),
            ],
          );
        },
      ),
    );
    if (confirmed == null || !mounted) return;
    final updated = widget.controller.reportTripDelay(
      widget.order.id,
      delayMinutes: confirmed,
    );
    if (updated == null) return;
    FloatingToast.show(
      context,
      message:
          'Estimasi keterlambatan +$confirmed menit tercatat (ETA ${updated.trackingEtaMinutes} mnt).',
      type: ToastType.info,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final order = widget.order;
    final isReady = widget.controller.isJobReadyConfirmed(order.id);
    final sopSteps = widget.controller.sopStepsForJob(order.id);
    final completedSop = sopSteps.where((s) => s.isCompleted).length;
    final activeIdx = _resolveActiveStepIdx(order);
    final incentiveIdr = order.feeWorker ?? 150000;
    final savedDecision = widget.controller.decisionSnapshotForJob(order.id);

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    PhosphorIconsFill.sparkle,
                    size: 18,
                    color: colors.info,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      'Legacy Decision Workspace',
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                  ),
                ],
              ),
              ServioButton.outline(
                key: const Key('legacy_workspace_toggle_button'),
                label: _expanded
                    ? 'Tutup Legacy Workspace'
                    : 'Buka Legacy Decision Workspace',
                onPressed: () => setState(() => _expanded = !_expanded),
              ),
            ],
          ),
          if (_expanded) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Master Stepper 10 Tahap',
              style: textTheme.caption.copyWith(
                color: colors.textMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (var i = 0; i < _masterSteps.length; i++)
                  _MasterStepPill(
                    stepNo: _masterSteps[i].stepNo,
                    label: _masterSteps[i].label,
                    isDone: i < activeIdx,
                    isCurrent: i == activeIdx,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ServioButton.workerHighContrast(
              key: const Key('legacy_mark_ready_button'),
              label: isReady
                  ? 'Kesiapan Kerja & APD Terkonfirmasi'
                  : 'Konfirmasi Kesiapan Kerja & APD',
              icon: PhosphorIconsBold.shieldCheck,
              workerTone: isReady
                  ? WorkerButtonTone.success
                  : WorkerButtonTone.warning,
              onPressed: isReady
                  ? null
                  : () {
                      widget.controller.markJobReady(order.id);
                      FloatingToast.show(
                        context,
                        message:
                            'Kesiapan dikonfirmasi: APD & peralatan siap.',
                        type: ToastType.success,
                      );
                    },
            ),
            const SizedBox(height: AppSpacing.md),
            _AiPreServiceCard(order: order),
            const SizedBox(height: AppSpacing.md),
            ServioButton.primary(
              key: const Key('legacy_open_decision_workspace_button'),
              label: 'Buka Workspace Keputusan Diagnosa',
              icon: PhosphorIconsBold.wrench,
              onPressed: () => WorkerDiagnosisDecisionSheet.show(
                context,
                order: order,
                controller: widget.controller,
              ),
            ),
            if (savedDecision.additionalItems.isNotEmpty ||
                savedDecision.providerAuthStatus == 'SUBMITTED') ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Keputusan Tersimpan: ${savedDecision.presenceMode} · '
                '${savedDecision.sparepartChoice.title} · '
                'Auth: ${savedDecision.providerAuthStatus}',
                style: textTheme.microLabel.copyWith(
                  color: colors.primaryBright,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Text(
                  'Checklist SOP Lapangan',
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                StatusBadge(
                  label: '$completedSop / ${sopSteps.length} SOP Selesai',
                  tone: completedSop == sopSteps.length
                      ? StatusBadgeTone.success
                      : StatusBadgeTone.info,
                  compact: true,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final step in sopSteps)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: InkWell(
                  key: Key('legacy_sop_step_${step.id}'),
                  onTap: () => widget.controller.toggleSopStep(order.id, step.id),
                  borderRadius: AppRadius.inputAll,
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: step.isCompleted
                          ? colors.successSubtle
                          : colors.surfaceSoft,
                      borderRadius: AppRadius.inputAll,
                      border: Border.all(
                        color: step.isCompleted
                            ? colors.success.withValues(alpha: 0.45)
                            : colors.border,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          step.isCompleted
                              ? PhosphorIconsFill.checkSquare
                              : PhosphorIconsRegular.square,
                          size: 20,
                          color: step.isCompleted
                              ? colors.success
                              : colors.textMuted,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                step.title,
                                style: textTheme.caption.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                step.description,
                                style: textTheme.microLabel.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                              if (step.requiresPhoto) ...[
                                const SizedBox(height: 2),
                                const StatusBadge(
                                  label: 'Wajib Foto',
                                  icon: PhosphorIconsRegular.camera,
                                  tone: StatusBadgeTone.info,
                                  compact: true,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: AppSpacing.cardPadding,
              decoration: BoxDecoration(
                color: colors.surfaceSoft,
                borderRadius: AppRadius.cardAll,
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      Text(
                        'Checkpoint Perjalanan & Insentif Teknisi',
                        style: textTheme.bodySecondary.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      ServioButton.outline(
                        key: const Key('legacy_delay_info_button'),
                        label: 'Info Keterlambatan',
                        icon: PhosphorIconsRegular.clockCountdown,
                        isExpanded: false,
                        onPressed: _openDelayModal,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Hak Insentif Teknisi: ${CurrencyFormatter.formatIdr(incentiveIdr)} · Garansi ${order.warrantyDays} Hari',
                    style: AppTypography.tabularStyle(
                      textTheme.caption.copyWith(
                        color: colors.primaryBright,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MasterStepPill extends StatelessWidget {
  const _MasterStepPill({
    required this.stepNo,
    required this.label,
    required this.isDone,
    required this.isCurrent,
  });

  final int stepNo;
  final String label;
  final bool isDone;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: isDone
            ? colors.successSubtle
            : isCurrent
            ? colors.skyLight
            : colors.surfaceSoft,
        borderRadius: AppRadius.pillAll,
        border: Border.all(
          color: isDone
              ? colors.success
              : isCurrent
              ? colors.primaryBright
              : colors.border,
        ),
      ),
      child: Text(
        '$stepNo. $label',
        style: AppTypography.tabularStyle(
          textTheme.microLabel.copyWith(
            color: isDone
                ? colors.success
                : isCurrent
                ? colors.primaryBright
                : colors.textMuted,
            fontWeight: isCurrent || isDone ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _AiPreServiceCard extends StatelessWidget {
  const _AiPreServiceCard({required this.order});

  final ServiceOrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final issues = order.symptoms.isNotEmpty
        ? order.symptoms
        : const [
            'Penurunan kapasitas kapasitor / relai start',
            'Tekanan sistem / sirkulasi tidak stabil',
          ];

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.skyLight,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Text(
                'AI Service Analysis & Persiapan Pra-Servis',
                style: textTheme.bodySecondary.copyWith(
                  color: colors.primaryBright,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const StatusBadge(
                label: 'Informasional',
                tone: StatusBadgeTone.info,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Indikasi awal untuk ${order.serviceTitle} (${order.brand}): lakukan uji tegangan, arus kerja, serta pemeriksaan komponen proteksi sebelum pembongkaran penuh.',
            style: textTheme.caption.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Kemungkinan Masalah: ${issues.join(' · ')}',
            style: textTheme.microLabel.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: 2),
          Text(
            'Kemungkinan Sparepart (Bawa Bila Tersedia): Kapasitor / Filter Drier / Sensor Termistor',
            style: textTheme.microLabel.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Batas Tanggung Jawab: Worker tetap Timeline Owner & penentu diagnosis aktual di lokasi. Analisis AI hanya membantu persiapan awal dan tidak mengunci pilihan teknisi.',
            style: textTheme.microLabel.copyWith(color: colors.textMuted),
          ),
        ],
      ),
    );
  }
}
