import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/service_order_controller.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';
import 'diagnosis_review_sections.dart';
import 'sparepart_source_sheet.dart';

/// Opens the technician diagnosis review & approval modal (`DiagnosisReviewModal`).
Future<void> showDiagnosisReviewSheet(
  BuildContext context, {
  required ServiceOrderController controller,
  required String orderId,
}) {
  return ServioBottomSheet.show<void>(
    context,
    title: 'Tinjauan Diagnosa & Biaya',
    subtitle: 'Periksa temuan teknisi sebelum memberi persetujuan',
    child: DiagnosisReviewSheet(controller: controller, orderId: orderId),
  );
}

/// Interactive diagnosis review sheet with approve, sparepart source edit, and reject reason validation.
class DiagnosisReviewSheet extends StatefulWidget {
  const DiagnosisReviewSheet({
    super.key,
    required this.controller,
    required this.orderId,
  });

  final ServiceOrderController controller;
  final String orderId;

  @override
  State<DiagnosisReviewSheet> createState() => _DiagnosisReviewSheetState();
}

class _DiagnosisReviewSheetState extends State<DiagnosisReviewSheet> {
  final TextEditingController _rejectController = TextEditingController();
  bool _showRejectForm = false;
  String? _rejectError;

  @override
  void dispose() {
    _rejectController.dispose();
    super.dispose();
  }

  Future<void> _handleApprove(ServiceOrderModel order) async {
    AppMotion.mediumHaptic();
    final updated = widget.controller.hasRemoteSupport
        ? await widget.controller.submitConsentRemote(
            orderId: order.id,
            decision: 'APPROVED',
          )
        : widget.controller.approveDiagnosis(order.id);
    if (!mounted) return;
    if (updated == null) {
      FloatingToast.show(
        context,
        message:
            widget.controller.syncError ??
            'Diagnosa tidak dapat disetujui pada status saat ini.',
        type: ToastType.error,
      );
      return;
    }
    FloatingToast.show(
      context,
      message: updated.subStatus == ServiceOrderSubStatus.executionPending
          ? 'Biaya disetujui. Silakan selesaikan pembayaran pengerjaan.'
          : 'Biaya disetujui. Teknisi segera memulai pengerjaan.',
      type: ToastType.success,
    );
    Navigator.of(context).pop();
  }

  Future<void> _handleReject(ServiceOrderModel order) async {
    final reason = _rejectController.text.trim();
    if (reason.length < 5) {
      setState(() {
        _rejectError = 'Alasan penolakan minimal 5 karakter.';
      });
      return;
    }
    AppMotion.mediumHaptic();
    final updated = widget.controller.hasRemoteSupport
        ? await widget.controller.submitConsentRemote(
            orderId: order.id,
            decision: 'REJECTED',
          )
        : widget.controller.rejectDiagnosis(
            order.id,
            rejectReason: reason,
          );
    if (!mounted) return;
    if (updated == null) {
      FloatingToast.show(
        context,
        message:
            widget.controller.syncError ??
            'Penolakan diagnosa tidak tersedia untuk status saat ini.',
        type: ToastType.error,
      );
      return;
    }
    FloatingToast.show(
      context,
      message: 'Diagnosa ditolak dan pesanan dibatalkan.',
      type: ToastType.warning,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final order = widget.controller.findOrderById(widget.orderId);
        final diagnosis = order?.diagnosis;
        if (order == null || diagnosis == null) {
          return EmptyStateView(
            title: 'Data Diagnosa Belum Tersedia',
            message: 'Teknisi belum mengunggah rincian diagnosa unit.',
            icon: PhosphorIconsRegular.stethoscope,
            actionLabel: 'Tutup',
            onAction: () => Navigator.of(context).pop(),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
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
                    order.orderNumber,
                    style: textTheme.h3.copyWith(color: colors.textPrimary),
                  ),
                  StatusBadge(
                    label: 'Versi v${diagnosis.version}',
                    tone: StatusBadgeTone.info,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            DiagnosisFindingsCard(diagnosis: diagnosis),
            const SizedBox(height: AppSpacing.md),
            DiagnosisCostCard(order: order, diagnosis: diagnosis),
            const SizedBox(height: AppSpacing.lg),
            ServioButton.primary(
              label: 'Setujui Biaya',
              icon: PhosphorIconsRegular.checkCircle,
              onPressed: () => _handleApprove(order),
            ),
            if (!widget.controller.hasRemoteSupport) ...[
              const SizedBox(height: AppSpacing.sm),
              ServioButton.outline(
                label: 'Ubah Sumber Sparepart',
                icon: PhosphorIconsRegular.package,
                onPressed: () => showSparepartSourceSheet(
                  context,
                  controller: widget.controller,
                  orderId: order.id,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            ServioButton.secondary(
              label: _showRejectForm ? 'Batal Tolak' : 'Tolak Diagnosa',
              icon: PhosphorIconsRegular.xCircle,
              onPressed: () {
                AppMotion.selectionHaptic();
                setState(() {
                  _showRejectForm = !_showRejectForm;
                  _rejectError = null;
                });
              },
            ),
            if (_showRejectForm) ...[
              const SizedBox(height: AppSpacing.md),
              ServioTextField(
                controller: _rejectController,
                label: 'Alasan Penolakan Diagnosa',
                hint: 'Minimal 5 karakter (mis. biaya melebihi anggaran)',
                errorText: _rejectError,
                maxLines: 3,
                onChanged: (_) {
                  if (_rejectError != null) {
                    setState(() => _rejectError = null);
                  }
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              ServioButton.primary(
                label: 'Kirim Penolakan Diagnosa',
                icon: PhosphorIconsRegular.paperPlaneTilt,
                onPressed: () => _handleReject(order),
              ),
            ],
          ],
        );
      },
    );
  }
}
