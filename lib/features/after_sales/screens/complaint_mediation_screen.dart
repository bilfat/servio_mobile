import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/after_sales_controller.dart';
import '../models/after_sales_models.dart';
import '../widgets/complaint_mediation_cards.dart';

/// Three-party dispute & escrow mediation screen (`/complaints/:caseId`, `CUST-26`).
class ComplaintMediationScreen extends StatefulWidget {
  const ComplaintMediationScreen({
    super.key,
    required this.caseId,
    this.controller,
  });

  final String caseId;
  final AfterSalesController? controller;

  @override
  State<ComplaintMediationScreen> createState() =>
      _ComplaintMediationScreenState();
}

class _ComplaintMediationScreenState extends State<ComplaintMediationScreen> {
  AfterSalesController? _ownedController;
  final TextEditingController _replyController = TextEditingController();
  final List<String> _pendingPhotoLabels = <String>[];

  AfterSalesController get _controller =>
      widget.controller ?? (_ownedController ??= AfterSalesController());

  @override
  void dispose() {
    _replyController.dispose();
    _ownedController?.dispose();
    super.dispose();
  }

  void _attachEvidencePhoto() {
    if (_pendingPhotoLabels.length >= 3) {
      FloatingToast.show(
        context,
        message: 'Maksimal 3 foto bukti per balasan.',
        type: ToastType.warning,
      );
      return;
    }
    setState(() {
      _pendingPhotoLabels.add(
        'bukti_mediasi_${_pendingPhotoLabels.length + 1}.jpg',
      );
    });
  }

  Future<void> _confirmAcceptSolution(DisputeCaseModel dispute) async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Terima Solusi Mediasi?'),
        content: const Text(
          'Mitra akan dijadwalkan melakukan perbaikan ulang sesuai putusan CS.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Ya, Terima Solusi'),
          ),
        ],
      ),
    );
    if (approved == true && mounted) {
      _controller.acceptMediationSolution(dispute.id);
      FloatingToast.show(
        context,
        message: 'Solusi mediasi disetujui (Perbaikan Ulang).',
        type: ToastType.success,
      );
    }
  }

  Future<void> _openAppealSheet(DisputeCaseModel dispute) async {
    final appealReason = await SupervisorAppealSheet.show(
      context,
      escrowHeldAmount: dispute.escrowHeldAmount,
    );
    if (appealReason == null || !mounted) return;
    _controller.appealFullRefund(dispute.id, appealReason: appealReason);
    FloatingToast.show(
      context,
      message:
          'Banding diajukan ke Supervisor Resolusi Servio (maks. 2x24 jam).',
      type: ToastType.info,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final dispute = _controller.findDisputeById(widget.caseId);
        if (dispute == null) {
          return FocusedPageScaffold(
            title: 'Mediasi Komplain',
            body: Center(
              child: EmptyStateView(
                title: 'Kasus Mediasi Tidak Ditemukan',
                message: 'Nomor kasus komplain tidak tersedia.',
                actionLabel: 'Kembali',
                onAction: () => Navigator.of(context).maybePop(),
              ),
            ),
          );
        }

        final colors = context.servioColors;
        final textTheme = context.servioText;
        final isResolved =
            dispute.status == DisputeCaseStatus.resolvedRework ||
            dispute.status == DisputeCaseStatus.resolvedRefund ||
            dispute.status == DisputeCaseStatus.resolved;
        final isUnderAppeal = dispute.status == DisputeCaseStatus.underAppeal;

        return FocusedPageScaffold(
          title: dispute.caseNumber,
          subtitle: '${dispute.orderNumber} · ${dispute.title}',
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              if (isUnderAppeal) ...[
                SupervisorAppealBanner(dispute: dispute),
                const SizedBox(height: AppSpacing.md),
              ],
              DisputeReasonAndPartiesCards(dispute: dispute),
              const SizedBox(height: AppSpacing.md),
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
                          Text(
                            'Rekomendasi Putusan CS',
                            style: textTheme.h3.copyWith(
                              color: colors.primaryBright,
                            ),
                          ),
                          StatusBadge(
                            label: dispute.status.labelId,
                            tone: isResolved
                                ? StatusBadgeTone.success
                                : StatusBadgeTone.warning,
                            compact: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      dispute.csRecommendation,
                      style: textTheme.bodyPrimary.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Dana Escrow Tertahan: ${CurrencyFormatter.formatIdr(dispute.escrowHeldAmount)}',
                      style: AppTypography.tabularStyle(
                        textTheme.caption.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Timeline Diskusi 3 Pihak',
                style: textTheme.h3.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final msg in dispute.messages) ...[
                GlassContainer(
                  tier: GlassTier.solid,
                  borderRadius: AppRadius.inputAll,
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: StatusBadge(
                                label: '${msg.senderRoleLabel} · ${msg.senderName}',
                                tone: msg.senderRoleLabel.contains('Mediator') ||
                                        msg.senderRoleLabel.contains('Banding')
                                    ? StatusBadgeTone.info
                                    : StatusBadgeTone.neutral,
                                compact: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            msg.timeLabel,
                            style: textTheme.microLabel.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        msg.message,
                        style: textTheme.bodyPrimary.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      if (msg.photoLabels.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.sm),
                        MediationPhotoStrip(photoLabels: msg.photoLabels),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (!isResolved) ...[
                const SizedBox(height: AppSpacing.sm),
                ServioTextField(
                  key: const Key('dispute_reply_field'),
                  controller: _replyController,
                  label: 'Tanggapan Pelanggan',
                  hint: 'Tulis argumen atau fakta lapangan tambahan...',
                  maxLines: 3,
                ),
                if (_pendingPhotoLabels.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  MediationPhotoStrip(
                    photoLabels: _pendingPhotoLabels,
                    onRemoveAt: (idx) =>
                        setState(() => _pendingPhotoLabels.removeAt(idx)),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                ServioButton.outline(
                  label: 'Tambah Foto Bukti',
                  icon: PhosphorIconsRegular.paperclip,
                  onPressed: _attachEvidencePhoto,
                ),
                const SizedBox(height: AppSpacing.sm),
                ServioButton.outline(
                  label: 'Kirim Balasan',
                  icon: PhosphorIconsRegular.paperPlaneRight,
                  onPressed: () {
                    final res = _controller.sendDisputeMessage(
                      dispute.id,
                      _replyController.text,
                      photoLabels: _pendingPhotoLabels,
                    );
                    if (res == null) return;
                    _replyController.clear();
                    setState(() => _pendingPhotoLabels.clear());
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                ServioButton.primary(
                  label: 'Terima Solusi Mediasi',
                  icon: PhosphorIconsBold.handshake,
                  onPressed: () => _confirmAcceptSolution(dispute),
                ),
                if (!isUnderAppeal) ...[
                  const SizedBox(height: AppSpacing.sm),
                  ServioButton.secondary(
                    label: 'Ajukan Banding (Minta Refund Penuh)',
                    icon: PhosphorIconsBold.scales,
                    onPressed: () => _openAppealSheet(dispute),
                  ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}
