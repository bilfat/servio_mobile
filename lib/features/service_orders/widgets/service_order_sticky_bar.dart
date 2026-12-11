import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../shared/widgets/shopee_order_detail_cards.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';
import 'order_status_hero_config.dart';

/// Status-driven sticky bottom CTA bar for `05B` Service Order Detail (`CUST-13`).
class ServiceOrderStickyBar extends StatelessWidget {
  const ServiceOrderStickyBar({
    super.key,
    required this.order,
    required this.onAction,
    this.onChatProvider,
    this.onOpenWarrantyCenter,
  });

  final ServiceOrderModel order;
  final ValueChanged<OrderStatusActionType> onAction;
  final VoidCallback? onChatProvider;
  final VoidCallback? onOpenWarrantyCenter;

  @override
  Widget build(BuildContext context) {
    final spec = _resolveActions(order);

    return StickyBottomActionBar(
      primaryLabel: spec.primaryLabel,
      primaryIcon: spec.primaryIcon,
      onPrimaryPressed: spec.onPrimary,
      useBrandGradient: spec.useBrandGradient,
      secondaryLabel: spec.secondaryLabel,
      secondaryIcon: spec.secondaryIcon,
      onSecondaryPressed: spec.onSecondary,
    );
  }

  _StickyActionSpec _resolveActions(ServiceOrderModel order) {
    switch (order.subStatus) {
      case ServiceOrderSubStatus.diagnosisPending:
      case ServiceOrderSubStatus.executionPending:
      case ServiceOrderSubStatus.paymentOverdue:
        return _StickyActionSpec(
          primaryLabel: 'Bayar Sekarang',
          primaryIcon: PhosphorIconsRegular.creditCard,
          onPrimary: () => onAction(OrderStatusActionType.payNow),
          useBrandGradient: true,
          secondaryLabel: 'Batalkan Pesanan',
          secondaryIcon: PhosphorIconsRegular.xCircle,
          onSecondary: () => onAction(OrderStatusActionType.cancelOrder),
        );

      case ServiceOrderSubStatus.unassigned:
      case ServiceOrderSubStatus.assignedPending:
      case ServiceOrderSubStatus.workerAccepted:
        return _StickyActionSpec(
          primaryLabel: 'Detail Ringkasan',
          primaryIcon: PhosphorIconsRegular.fileText,
          onPrimary: () => onAction(OrderStatusActionType.openSummary),
          secondaryLabel: 'Batalkan Pesanan',
          secondaryIcon: PhosphorIconsRegular.xCircle,
          onSecondary: () => onAction(OrderStatusActionType.cancelOrder),
        );

      case ServiceOrderSubStatus.rescheduleProposed:
        return _StickyActionSpec(
          primaryLabel: 'Tanggapi Jadwal',
          primaryIcon: PhosphorIconsRegular.calendarCheck,
          onPrimary: () => onAction(OrderStatusActionType.respondReschedule),
          secondaryLabel: 'Batalkan',
          secondaryIcon: PhosphorIconsRegular.xCircle,
          onSecondary: () => onAction(OrderStatusActionType.cancelOrder),
        );

      case ServiceOrderSubStatus.workerOtw:
      case ServiceOrderSubStatus.workerArrived:
        return _StickyActionSpec(
          primaryLabel: 'Lacak Teknisi',
          primaryIcon: PhosphorIconsRegular.navigationArrow,
          onPrimary: () => onAction(OrderStatusActionType.trackTechnician),
          secondaryLabel: 'Batalkan',
          secondaryIcon: PhosphorIconsRegular.xCircle,
          onSecondary: () => onAction(OrderStatusActionType.cancelOrder),
        );

      case ServiceOrderSubStatus.waitingCustomerConsent:
      case ServiceOrderSubStatus.inPersonConsentRecorded:
        return _StickyActionSpec(
          primaryLabel: 'Tinjau Diagnosa',
          primaryIcon: PhosphorIconsRegular.clipboardText,
          onPrimary: () => onAction(OrderStatusActionType.reviewDiagnosis),
          secondaryLabel: 'Ubah Sparepart',
          secondaryIcon: PhosphorIconsRegular.package,
          onSecondary: () => onAction(OrderStatusActionType.changeSparepartSource),
        );

      case ServiceOrderSubStatus.workFinished:
      case ServiceOrderSubStatus.waitingWorkerCloseVisit:
      case ServiceOrderSubStatus.visitClosed:
      case ServiceOrderSubStatus.awaitingCustomerConfirmation:
        return _StickyActionSpec(
          primaryLabel: 'Pekerjaan Telah Selesai',
          primaryIcon: PhosphorIconsRegular.checkCircle,
          onPrimary: () => onAction(OrderStatusActionType.confirmCompletion),
          useBrandGradient: true,
          secondaryLabel: 'Lihat Bukti',
          secondaryIcon: PhosphorIconsRegular.images,
          onSecondary: () => onAction(OrderStatusActionType.viewProof),
        );

      case ServiceOrderSubStatus.completedNormal:
      case ServiceOrderSubStatus.autoCompleted72h:
        final hasWarranty = order.warrantyDays > 0;
        final secondaryLabel = hasWarranty
            ? (order.warrantyClaimId != null
                  ? 'Pusat Garansi'
                  : 'Ajukan Klaim Garansi')
            : 'Detail Ringkasan';
        final secondaryIcon = hasWarranty
            ? PhosphorIconsRegular.shieldCheck
            : PhosphorIconsRegular.fileText;
        final VoidCallback secondaryAction = hasWarranty
            ? (order.warrantyClaimId != null && onOpenWarrantyCenter != null
                  ? onOpenWarrantyCenter!
                  : () => onAction(OrderStatusActionType.claimWarranty))
            : () => onAction(OrderStatusActionType.openSummary);

        return _StickyActionSpec(
          primaryLabel: order.isReviewed ? 'Lihat Bukti' : 'Beri Ulasan',
          primaryIcon: order.isReviewed
              ? PhosphorIconsRegular.images
              : PhosphorIconsRegular.star,
          onPrimary: () => onAction(
            order.isReviewed
                ? OrderStatusActionType.viewProof
                : OrderStatusActionType.giveReview,
          ),
          secondaryLabel: secondaryLabel,
          secondaryIcon: secondaryIcon,
          onSecondary: secondaryAction,
        );

      case ServiceOrderSubStatus.cancelledSparepartUnavailable:
        final draft = order.followUpDraft;
        final draftStatus = (draft?.status ?? 'DRAFT').toUpperCase();
        final canConfirmDraft = draft == null || draftStatus == 'DRAFT';
        if (canConfirmDraft) {
          return _StickyActionSpec(
            primaryLabel: 'Lanjutkan Perbaikan',
            primaryIcon: PhosphorIconsRegular.arrowClockwise,
            onPrimary: () => onAction(OrderStatusActionType.rebookSurveyFree),
            secondaryLabel: (order.isSurveyPaid || order.refundAmountIdr != null)
                ? 'Cek Saldo S-Pay'
                : 'Detail Ringkasan',
            secondaryIcon: (order.isSurveyPaid || order.refundAmountIdr != null)
                ? PhosphorIconsRegular.wallet
                : PhosphorIconsRegular.fileText,
            onSecondary: () => onAction(
              (order.isSurveyPaid || order.refundAmountIdr != null)
                  ? OrderStatusActionType.viewSpayRefund
                  : OrderStatusActionType.openSummary,
            ),
          );
        }
        return _cancelledFallbackSpec(order);

      case ServiceOrderSubStatus.cancelledBeforeOtw:
      case ServiceOrderSubStatus.cancelledDiagnosisUnpaid:
      case ServiceOrderSubStatus.cancelledPriceRejected:
      case ServiceOrderSubStatus.cancelledRemoteTimeout:
      case ServiceOrderSubStatus.cancelledOperationalFailure:
      case ServiceOrderSubStatus.cancelledProviderRejected:
        final draft = order.followUpDraft;
        final draftStatus = (draft?.status ?? 'DRAFT').toUpperCase();
        if (draft != null && draftStatus == 'DRAFT') {
          return _StickyActionSpec(
            primaryLabel: 'Lanjutkan Perbaikan',
            primaryIcon: PhosphorIconsRegular.arrowClockwise,
            onPrimary: () => onAction(OrderStatusActionType.rebookSurveyFree),
            secondaryLabel:
                (order.isSurveyPaid || order.refundAmountIdr != null)
                ? 'Cek Saldo S-Pay'
                : 'Detail Ringkasan',
            secondaryIcon:
                (order.isSurveyPaid || order.refundAmountIdr != null)
                ? PhosphorIconsRegular.wallet
                : PhosphorIconsRegular.fileText,
            onSecondary: () => onAction(
              (order.isSurveyPaid || order.refundAmountIdr != null)
                  ? OrderStatusActionType.viewSpayRefund
                  : OrderStatusActionType.openSummary,
            ),
          );
        }
        return _cancelledFallbackSpec(order);

      case ServiceOrderSubStatus.diagnosing:
      case ServiceOrderSubStatus.priceApproved:
      case ServiceOrderSubStatus.executing:
        return _StickyActionSpec(
          primaryLabel: 'Detail Ringkasan',
          primaryIcon: PhosphorIconsRegular.fileText,
          onPrimary: () => onAction(OrderStatusActionType.openSummary),
          secondaryLabel: onChatProvider != null ? 'Chat Provider' : 'Riwayat',
          secondaryIcon: onChatProvider != null
              ? PhosphorIconsRegular.storefront
              : PhosphorIconsRegular.clockCounterClockwise,
          onSecondary:
              onChatProvider ??
              () => onAction(OrderStatusActionType.openHistory),
        );
    }
  }

  _StickyActionSpec _cancelledFallbackSpec(ServiceOrderModel order) {
    if (order.isSurveyPaid ||
        order.refundAmountIdr != null ||
        order.providerDecisionStatus == 'REJECTED') {
      return _StickyActionSpec(
        primaryLabel: 'Cek Saldo S-Pay',
        primaryIcon: PhosphorIconsRegular.wallet,
        onPrimary: () => onAction(OrderStatusActionType.viewSpayRefund),
        secondaryLabel: 'Detail Ringkasan',
        secondaryIcon: PhosphorIconsRegular.fileText,
        onSecondary: () => onAction(OrderStatusActionType.openSummary),
      );
    }
    return _StickyActionSpec(
      primaryLabel: 'Detail Ringkasan',
      primaryIcon: PhosphorIconsRegular.fileText,
      onPrimary: () => onAction(OrderStatusActionType.openSummary),
      secondaryLabel: onChatProvider != null ? 'Chat Provider' : null,
      secondaryIcon: PhosphorIconsRegular.storefront,
      onSecondary: onChatProvider,
    );
  }
}

class _StickyActionSpec {
  const _StickyActionSpec({
    required this.primaryLabel,
    required this.primaryIcon,
    required this.onPrimary,
    this.useBrandGradient = false,
    this.secondaryLabel,
    this.secondaryIcon,
    this.onSecondary,
  });

  final String primaryLabel;
  final IconData primaryIcon;
  final VoidCallback onPrimary;
  final bool useBrandGradient;
  final String? secondaryLabel;
  final IconData? secondaryIcon;
  final VoidCallback? onSecondary;
}
