import 'package:flutter/material.dart';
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
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/service_order_controller.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';
import '../widgets/proof_review_sections.dart';

enum _ProofMediaFilter {
  all('Semua'),
  before('Before'),
  after('After');

  const _ProofMediaFilter(this.label);
  final String label;
}

/// Focused Before-After Proof Review screen (`CUST-15`, `/proof/:orderId`).
class ProofReviewScreen extends StatefulWidget {
  const ProofReviewScreen({
    super.key,
    required this.orderId,
    this.serviceOrderController,
  });

  final String orderId;
  final ServiceOrderController? serviceOrderController;

  @override
  State<ProofReviewScreen> createState() => _ProofReviewScreenState();
}

class _ProofReviewScreenState extends State<ProofReviewScreen> {
  ServiceOrderController? _ownedController;
  _ProofMediaFilter _filter = _ProofMediaFilter.all;

  ServiceOrderController get _controller =>
      widget.serviceOrderController ??
      (_ownedController ??= ServiceOrderController());

  @override
  void initState() {
    super.initState();
    if (_controller.hasRemoteSupport) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _controller.syncOrderDetailRemote(widget.orderId);
        }
      });
    }
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  StatusBadgeTone _toneForStatus(ProofReviewStatus status) {
    return switch (status) {
      ProofReviewStatus.pendingReview => StatusBadgeTone.info,
      ProofReviewStatus.verified => StatusBadgeTone.success,
      ProofReviewStatus.revisionRequested => StatusBadgeTone.warning,
    };
  }

  Future<void> _approveProof(ProofReviewModel review) async {
    AppMotion.mediumHaptic();
    if (_controller.hasRemoteSupport) {
      final updated = await _controller.completeOrderRemote(review.orderId);
      if (!mounted) return;
      if (updated == null) {
        FloatingToast.show(
          context,
          message:
              _controller.syncError ??
              'Bukti pekerjaan tidak dapat disetujui saat ini.',
          type: ToastType.error,
        );
        return;
      }
      FloatingToast.show(
        context,
        message:
            'Bukti pekerjaan disetujui! Melanjutkan ke konfirmasi selesai.',
        type: ToastType.success,
      );
      Navigator.of(
        context,
      ).pushReplacementNamed(RouteNames.serviceCompletion(review.orderId));
      return;
    }

    final updated = _controller.approveProof(review.orderId);
    if (!mounted) return;
    if (updated == null) {
      FloatingToast.show(
        context,
        message: 'Bukti pekerjaan tidak dapat disetujui saat ini.',
        type: ToastType.error,
      );
      return;
    }
    FloatingToast.show(
      context,
      message: 'Bukti pekerjaan disetujui! Melanjutkan ke konfirmasi selesai.',
      type: ToastType.success,
    );
    Navigator.of(
      context,
    ).pushReplacementNamed(RouteNames.serviceCompletion(review.orderId));
  }

  Future<void> _openRevisionSheet(ProofReviewModel review) async {
    AppMotion.lightHaptic();
    final notes = await ServioBottomSheet.show<String>(
      context,
      title: 'Minta Revisi Bukti Pekerjaan',
      subtitle: 'Jelaskan bagian pekerjaan atau dokumentasi yang perlu diperbaiki',
      child: RevisionNotesSheet(
        initialText: review.proof.revisionNotes ?? '',
      ),
    );
    if (!mounted || notes == null) return;

    if (_controller.hasRemoteSupport) {
      final raised = await _controller.raiseIssueRemote(
        orderId: review.orderId,
        issueKind: 'REWORK_REQUEST',
        description: notes,
      );
      if (!mounted) return;
      FloatingToast.show(
        context,
        message: raised
            ? 'Permintaan revisi dikirim ke ${review.workerName}.'
            : (_controller.syncError ?? 'Permintaan revisi gagal dikirim.'),
        type: raised ? ToastType.warning : ToastType.error,
      );
      return;
    }

    final updated = _controller.requestProofRevision(
      review.orderId,
      revisionNotes: notes,
    );
    if (!mounted) return;
    if (updated == null) {
      FloatingToast.show(
        context,
        message: 'Permintaan revisi gagal dikirim.',
        type: ToastType.error,
      );
      return;
    }
    FloatingToast.show(
      context,
      message: 'Permintaan revisi dikirim ke ${review.workerName}.',
      type: ToastType.warning,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final review = _controller.findProofReviewByOrderId(widget.orderId);
        if (review == null) {
          return FocusedPageScaffold(
            title: 'Tinjauan Bukti Pekerjaan',
            subtitle: widget.orderId,
            body: EmptyStateView(
              title: 'Bukti Pekerjaan Tidak Ditemukan',
              message:
                  'Belum ada laporan bukti pengerjaan untuk pesanan "${widget.orderId}".',
              icon: PhosphorIconsRegular.images,
              actionLabel: 'Kembali',
              onAction: () => Navigator.of(context).maybePop(),
            ),
          );
        }

        final proof = review.proof;
        final isVerified = proof.status == ProofReviewStatus.verified;
        final isRevisionRequested =
            proof.status == ProofReviewStatus.revisionRequested;
        final showBefore =
            _filter == _ProofMediaFilter.all ||
            _filter == _ProofMediaFilter.before;
        final showAfter =
            _filter == _ProofMediaFilter.all ||
            _filter == _ProofMediaFilter.after;

        return FocusedPageScaffold(
          title: 'Tinjauan Bukti Pekerjaan',
          subtitle: '${review.orderNumber} · ${review.workerName}',
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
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
                            review.serviceTitle,
                            style: textTheme.h3.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                          StatusBadge(
                            label: proof.status.labelId,
                            tone: _toneForStatus(proof.status),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      proof.summary,
                      style: textTheme.bodySecondary.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (proof.revisionNotes != null &&
                  proof.revisionNotes!.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: AppSpacing.cardPadding,
                  decoration: BoxDecoration(
                    color: colors.warningSubtle,
                    borderRadius: AppRadius.cardAll,
                    border: Border.all(
                      color: colors.warning.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Catatan Revisi Pelanggan',
                        style: textTheme.caption.copyWith(
                          color: colors.warning,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        proof.revisionNotes!,
                        style: textTheme.bodySecondary.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final item in _ProofMediaFilter.values)
                      ProofFilterPill(
                        label: item.label,
                        selected: _filter == item,
                        onTap: () {
                          AppMotion.selectionHaptic();
                          setState(() => _filter = item);
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              ProofComparisonGalleryCard(
                beforeLabels: showBefore ? proof.beforeLabels : const [],
                afterLabels: showAfter ? proof.afterLabels : const [],
              ),
              const SizedBox(height: AppSpacing.md),
              ProofTestedParametersCard(parameters: proof.testedParameters),
              const SizedBox(height: AppSpacing.md),
              ProofSopChecklistCard(items: proof.sopChecked),
              const SizedBox(height: AppSpacing.lg),
              ServioButton.primary(
                label: 'Setujui Bukti',
                icon: PhosphorIconsRegular.checkCircle,
                onPressed: isVerified ? null : () => _approveProof(review),
              ),
              const SizedBox(height: AppSpacing.sm),
              ServioButton.outline(
                label: 'Minta Revisi',
                icon: PhosphorIconsRegular.arrowCounterClockwise,
                onPressed: (isVerified || isRevisionRequested)
                    ? null
                    : () => _openRevisionSheet(review),
              ),
            ],
          ),
        );
      },
    );
  }
}
