import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/countdown_timer_pill.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../after_sales/controllers/after_sales_controller.dart';
import '../controllers/service_order_controller.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';
import '../widgets/order_review_warranty_sheets.dart';
import '../widgets/service_completion_sections.dart';

/// Focused Service Completion & Escrow Release screen (`CUST-15`, `/completion/:orderId`).
class ServiceCompletionScreen extends StatefulWidget {
  const ServiceCompletionScreen({
    super.key,
    required this.orderId,
    this.serviceOrderController,
    this.afterSalesController,
  });

  final String orderId;
  final ServiceOrderController? serviceOrderController;
  final AfterSalesController? afterSalesController;

  @override
  State<ServiceCompletionScreen> createState() =>
      _ServiceCompletionScreenState();
}

class _ServiceCompletionScreenState extends State<ServiceCompletionScreen> {
  static const int _initialEscrowSeconds = 1421; // 23:41

  ServiceOrderController? _ownedController;
  Timer? _countdownTimer;
  int _remainingSeconds = _initialEscrowSeconds;
  bool _disputeSubmitted = false;

  ServiceOrderController get _controller =>
      widget.serviceOrderController ??
      (_ownedController ??= ServiceOrderController());

  @override
  void initState() {
    super.initState();
    if (_controller.hasRemoteSupport) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(_controller.syncOrderDetailRemote(widget.orderId));
        }
      });
    }
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 0) {
        timer.cancel();
        return;
      }
      setState(() {
        _remainingSeconds--;
        if (_remainingSeconds <= 0) {
          timer.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _ownedController?.dispose();
    super.dispose();
  }

  Future<void> _confirmCompletion(ServiceOrderModel order) async {
    AppMotion.mediumHaptic();
    if (_controller.hasRemoteSupport) {
      final updated = await _controller.completeOrderRemote(order.id);
      if (!mounted) return;
      if (updated == null) {
        FloatingToast.show(
          context,
          message:
              _controller.syncError ??
              'Konfirmasi selesai tidak tersedia untuk status saat ini.',
          type: ToastType.error,
        );
        return;
      }
      _countdownTimer?.cancel();
      FloatingToast.show(
        context,
        message:
            'Pekerjaan selesai! Dana Escrow dilepas ke ${updated.providerName}.',
        type: ToastType.success,
      );
      return;
    }

    final updated = _controller.confirmCompletion(order.id);
    if (!mounted) return;
    if (updated == null) {
      FloatingToast.show(
        context,
        message: 'Konfirmasi selesai tidak tersedia untuk status saat ini.',
        type: ToastType.error,
      );
      return;
    }
    _countdownTimer?.cancel();
    FloatingToast.show(
      context,
      message: 'Pekerjaan selesai! Dana Escrow dilepas ke ${updated.providerName}.',
      type: ToastType.success,
    );
  }

  Future<void> _openComplaintDialog(ServiceOrderModel order) async {
    AppMotion.lightHaptic();
    if (_controller.hasRemoteSupport) {
      final issueCtrl = TextEditingController();
      final issueText = await showDialog<String>(
        context: context,
        builder: (dialogContext) {
          final colors = dialogContext.servioColors;
          final textTheme = dialogContext.servioText;
          return AlertDialog(
            title: Text(
              'Laporkan Kendala Pekerjaan',
              style: textTheme.h3.copyWith(color: colors.textPrimary),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dana penyelesaian untuk ${order.orderNumber} akan ditahan hingga kendala diselesaikan.',
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: issueCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Jelaskan kendala hasil pengerjaan...',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Batal'),
              ),
              TextButton(
                onPressed: () {
                  final text = issueCtrl.text.trim();
                  if (text.length < 5) return;
                  Navigator.of(dialogContext).pop(text);
                },
                child: Text(
                  'Kirim Laporan',
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          );
        },
      );
      issueCtrl.dispose();
      if (!mounted || issueText == null) return;
      final ok = await _controller.raiseIssueRemote(
        orderId: order.id,
        issueKind: 'COMPLETION_DISPUTE',
        description: issueText,
      );
      if (!mounted) return;
      if (ok) {
        setState(() => _disputeSubmitted = true);
      }
      FloatingToast.show(
        context,
        message: ok
            ? 'Laporan kendala dikirim ke tim operasional SERVIO.'
            : (_controller.syncError ?? 'Gagal mengirim laporan kendala.'),
        type: ok ? ToastType.warning : ToastType.error,
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final colors = dialogContext.servioColors;
        final textTheme = dialogContext.servioText;
        return AlertDialog(
          title: Text(
            'Ajukan Mediasi & Komplain?',
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          content: Text(
            'Dana Escrow untuk ${order.orderNumber} akan ditahan sementara oleh tim Mediasi Servio hingga kendala diselesaikan.',
            style: textTheme.bodySecondary.copyWith(
              color: colors.textSecondary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                'Lanjutkan ke Mediasi',
                style: textTheme.bodySecondary.copyWith(
                  color: colors.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );
    if (!mounted || confirmed != true) return;
    widget.afterSalesController?.ensureServiceDispute(
      orderId: order.id,
      orderNumber: order.orderNumber,
      title: 'Komplain Penyelesaian ${order.serviceTitle}',
      escrowHeldAmount: order.grandTotal,
    );
    setState(() => _disputeSubmitted = true);
    FloatingToast.show(
      context,
      message: 'Komplain dicatat ke Mediasi Servio (complaints/disp-901).',
      type: ToastType.warning,
    );
    Navigator.of(context).pushNamed(RouteNames.complaintDetail('disp-901'));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final order = _controller.findOrderById(widget.orderId);
        if (order == null) {
          return FocusedPageScaffold(
            title: 'Konfirmasi Penyelesaian',
            subtitle: widget.orderId,
            body: EmptyStateView(
              title: 'Pesanan Tidak Ditemukan',
              message:
                  'Data penyelesaian untuk pesanan "${widget.orderId}" tidak tersedia.',
              icon: PhosphorIconsRegular.sealCheck,
              actionLabel: 'Kembali',
              onAction: () => Navigator.of(context).maybePop(),
            ),
          );
        }

        final isCompleted = order.mainStatus == ServiceOrderMainStatus.completed;
        final isCancelled = order.mainStatus == ServiceOrderMainStatus.cancelled;
        final canConfirm = !order.subStatus.isTerminal && !_disputeSubmitted;

        return FocusedPageScaffold(
          title: 'Konfirmasi Penyelesaian',
          subtitle: '${order.orderNumber} · ${order.providerName}',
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
                          StatusBadge(
                            label: isCancelled
                                ? order.subStatus.labelId
                                : isCompleted
                                ? 'Escrow Dilepas'
                                : _disputeSubmitted
                                ? 'Dalam Mediasi'
                                : 'Menunggu Konfirmasi',
                            tone: isCancelled
                                ? StatusBadgeTone.error
                                : isCompleted
                                ? StatusBadgeTone.success
                                : _disputeSubmitted
                                ? StatusBadgeTone.error
                                : StatusBadgeTone.warning,
                          ),
                          if (!order.subStatus.isTerminal)
                            CountdownTimerPill(
                              remainingSeconds: _remainingSeconds,
                              prefixLabel: 'Auto-Release',
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      order.serviceTitle,
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Teknisi: ${order.workerName ?? '-'} · ${order.scheduledDateLabel}',
                      style: textTheme.bodySecondary.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (isCancelled)
                CompletionCancelledNotice(order: order)
              else
                CompletionEscrowProtectionCard(order: order),
              const SizedBox(height: AppSpacing.md),
              CompletionCostSummaryCard(order: order),
              if (_disputeSubmitted) ...[
                const SizedBox(height: AppSpacing.md),
                MediationTicketNotice(orderNumber: order.orderNumber),
              ],
              const SizedBox(height: AppSpacing.lg),
              if (!isCompleted) ...[
                ServioButton.primary(
                  label: 'Konfirmasi Pekerjaan Selesai',
                  icon: PhosphorIconsRegular.sealCheck,
                  onPressed: canConfirm ? () => _confirmCompletion(order) : null,
                ),
                const SizedBox(height: AppSpacing.sm),
                ServioButton.outline(
                  label: 'Laporkan Kendala / Komplain',
                  icon: PhosphorIconsRegular.warningCircle,
                  onPressed: isCancelled || _disputeSubmitted
                      ? null
                      : () => _openComplaintDialog(order),
                ),
              ] else ...[
                ServioButton.primary(
                  label: order.isReviewed
                      ? 'Lihat Ulasan (${order.customerRating}★)'
                      : 'Beri Ulasan Layanan',
                  icon: PhosphorIconsRegular.star,
                  onPressed: () => showOrderReviewSheet(
                    context,
                    controller: _controller,
                    orderId: order.id,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ServioButton.outline(
                  label: 'Ulasan Lengkap',
                  icon: PhosphorIconsRegular.starHalf,
                  onPressed: () => Navigator.of(
                    context,
                  ).pushNamed(RouteNames.orderReview(order.id)),
                ),
                const SizedBox(height: AppSpacing.sm),
                ServioButton.outline(
                  label: 'Lihat Detail Pesanan',
                  icon: PhosphorIconsRegular.receipt,
                  onPressed: () => Navigator.of(
                    context,
                  ).pushReplacementNamed(RouteNames.orderDetail(order.id)),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
