import 'package:servio_mobile/data/mock/mock_product_orders_05a_extra.dart';
import 'package:servio_mobile/features/product_orders/models/product_order_enums.dart';
import 'package:servio_mobile/features/product_orders/models/product_order_models.dart';
import 'package:servio_mobile/features/service_orders/models/product_order_summary_model.dart';

/// Pure `05A` checkout and product order state-transition helpers (`CUST-18`..`CUST-20`).
class ProductOrderTransitions {
  const ProductOrderTransitions._();

  static CheckoutGroupModel? applySwitchPaymentChannel(
    CheckoutGroupModel current,
    ProductPaymentChannel channel,
  ) {
    if (current.paymentStatus != CheckoutPaymentStatus.pending) return null;
    final newPaymentFee = channel.gatewayFee;
    final newTotal =
        current.itemsSubtotal +
        current.shippingFee +
        current.customerServiceFee +
        newPaymentFee +
        current.customerTax;
    return current.copyWith(
      paymentChannel: channel,
      channelDeadline: DateTime.now().add(const Duration(minutes: 15)),
      customerPaymentFee: newPaymentFee,
      totalAmount: newTotal,
    );
  }

  static ProductOrderModel applyOrderPaymentChannelSwitch(
    ProductOrderModel order, {
    required ProductPaymentChannel channel,
    required int newPaymentFee,
    required bool isFeeBearing,
  }) {
    if (!isFeeBearing) {
      return order.copyWith(paymentChannel: channel);
    }
    final adjustedTotal =
        order.totalAmount - order.customerPaymentFee + newPaymentFee;
    return order.copyWith(
      paymentChannel: channel,
      customerPaymentFee: newPaymentFee,
      totalAmount: adjustedTotal,
    );
  }

  static CheckoutGroupModel? applyRegenerateQr(CheckoutGroupModel current) {
    if (current.paymentStatus != CheckoutPaymentStatus.pending) return null;
    return current.copyWith(
      qrSeedVersion: current.qrSeedVersion + 1,
      channelDeadline: DateTime.now().add(const Duration(minutes: 15)),
    );
  }

  static ProductOrderModel markOrderPaidConfirmed(
    ProductOrderModel order,
    ProductPaymentChannel channel,
  ) {
    return order.copyWith(
      paymentStatus: CheckoutPaymentStatus.paid,
      canonicalStatus: CanonicalOrderStatus.confirmed,
      clearPaymentDeadline: true,
      trackingCode: order.trackingCode == 'MENUNGGU-BAYAR'
          ? 'CONFIRMED-${order.id.toUpperCase()}'
          : order.trackingCode,
      checkpoints: appendCheckpoint(
        order.checkpoints,
        ShipmentCheckpoint(
          title: 'Pembayaran Terverifikasi via ${channel.label}',
          location: 'SERVIO Finance',
          timestampLabel: 'Baru saja',
        ),
      ),
    );
  }

  static ProductOrderModel markOrderUnpaidCancelled(
    ProductOrderModel order,
    String reason,
  ) {
    return order.copyWith(
      paymentStatus: CheckoutPaymentStatus.cancelled,
      canonicalStatus: CanonicalOrderStatus.cancelled,
      clearPaymentDeadline: true,
      trackingCode: 'CANCELLED',
      cancelReason: reason,
      checkpoints: appendCheckpoint(
        order.checkpoints,
        const ShipmentCheckpoint(
          title: 'Checkout Dibatalkan Sebelum Pembayaran',
          location: 'SERVIO Order Hub',
          timestampLabel: 'Baru saja',
        ),
      ),
    );
  }

  static ProductOrderModel? applyCancelConfirmedOrder(
    ProductOrderModel current, {
    required String reason,
  }) {
    final trimmed = reason.trim();
    if (trimmed.isEmpty ||
        current.canonicalStatus != CanonicalOrderStatus.confirmed) {
      return null;
    }
    return current.copyWith(
      canonicalStatus: CanonicalOrderStatus.cancelled,
      refundStatus: 'SUCCEEDED',
      refundAmount: current.totalAmount,
      cancelReason: trimmed,
      trackingCode: 'CANCELLED',
      checkpoints: appendCheckpoint(
        current.checkpoints,
        const ShipmentCheckpoint(
          title: 'Pesanan Dibatalkan & Dana 100% Dikembalikan ke S-Pay',
          location: 'SERVIO Finance',
          timestampLabel: 'Baru saja',
        ),
      ),
    );
  }

  static ProductOrderModel? applyRequestCancellationProcessing(
    ProductOrderModel current, {
    required String reason,
  }) {
    final trimmed = reason.trim();
    if (trimmed.isEmpty ||
        current.canonicalStatus != CanonicalOrderStatus.processing ||
        current.cancellationRequestPending) {
      return null;
    }
    return current.copyWith(
      cancellationRequestPending: true,
      cancellationSlaNote:
          'Menunggu persetujuan toko (maks 12 jam operasional)',
      cancelReason: trimmed,
      checkpoints: appendCheckpoint(
        current.checkpoints,
        const ShipmentCheckpoint(
          title: 'Pengajuan Pembatalan Dikirim ke Toko (SLA 12 Jam)',
          location: 'SERVIO Order Hub',
          timestampLabel: 'Baru saja',
        ),
      ),
    );
  }

  static ProductOrderModel? applyConfirmDelivered(ProductOrderModel current) {
    if (current.canonicalStatus != CanonicalOrderStatus.delivered) return null;
    return current.copyWith(
      canonicalStatus: CanonicalOrderStatus.completed,
      checkpoints: appendCheckpoint(
        current.checkpoints,
        const ShipmentCheckpoint(
          title: 'Pesanan Diterima & Dikonfirmasi Pelanggan',
          location: 'Alamat Penerima',
          timestampLabel: 'Baru saja',
        ),
      ),
    );
  }

  static ProductOrderModel? applySubmitProductReturn(
    ProductOrderModel current, {
    required String returnId,
    required List<String> itemProductIds,
    required int returnQuantity,
    required String chosenSolution,
    required String reason,
    required String description,
    required List<String> photoLabels,
  }) {
    final isEligibleStatus =
        current.canonicalStatus == CanonicalOrderStatus.delivered ||
        current.canonicalStatus == CanonicalOrderStatus.completed;
    final trimmedReason = reason.trim();
    final trimmedDescription = description.trim();
    final ownedIds = current.items.map((item) => item.productId).toSet();
    final allOwned =
        itemProductIds.isNotEmpty && itemProductIds.every(ownedIds.contains);
    final selectedIds = itemProductIds.toSet();
    final matchedItems = allOwned
        ? current.items
              .where((item) => selectedIds.contains(item.productId))
              .toList(growable: false)
        : const <ProductOrderLineSummary>[];
    final matchedTotalQty = matchedItems.fold<int>(
      0,
      (sum, item) => sum + item.quantity,
    );
    if (!isEligibleStatus ||
        current.returnRecord != null ||
        !allOwned ||
        returnQuantity < 1 ||
        returnQuantity > matchedTotalQty ||
        (chosenSolution != 'REFUND' && chosenSolution != 'REPLACEMENT') ||
        trimmedReason.isEmpty ||
        trimmedDescription.length < 10 ||
        photoLabels.length > 3) {
      return null;
    }

    final record = ProductReturnRecord(
      id: returnId,
      orderId: current.id,
      itemProductIds: List<String>.unmodifiable(selectedIds),
      returnQuantity: returnQuantity,
      chosenSolution: chosenSolution,
      reason: trimmedReason,
      description: trimmedDescription,
      photoLabels: List<String>.unmodifiable(photoLabels),
      status: 'SUBMITTED',
    );

    final estimatedRefund = _estimateReturnRefund(
      current,
      matchedItems,
      returnQuantity,
    );

    return current.copyWith(
      returnRecord: record,
      refundStatus: chosenSolution == 'REFUND' ? 'PENDING' : current.refundStatus,
      refundAmount: chosenSolution == 'REFUND'
          ? estimatedRefund
          : current.refundAmount,
    );
  }

  static int _estimateReturnRefund(
    ProductOrderModel order,
    List<ProductOrderLineSummary> matchedItems,
    int returnQuantity,
  ) {
    var remaining = returnQuantity;
    var refund = 0;
    for (final item in matchedItems) {
      if (remaining <= 0) break;
      final qtyForLine = remaining < item.quantity ? remaining : item.quantity;
      refund += qtyForLine * item.unitPrice;
      remaining -= qtyForLine;
    }
    return refund.clamp(0, order.itemsSubtotal);
  }

  static ProductOrderModel? applyAdvanceShipment(ProductOrderModel current) {
    return switch (current.canonicalStatus) {
      CanonicalOrderStatus.confirmed => current.copyWith(
        canonicalStatus: CanonicalOrderStatus.processing,
        trackingCode: current.trackingCode == 'MENUNGGU-BAYAR'
            ? 'PACK-${current.id.toUpperCase()}'
            : current.trackingCode,
        checkpoints: appendCheckpoint(
          current.checkpoints,
          ShipmentCheckpoint(
            title: 'Pesanan Sedang Disiapkan Penjual',
            location: current.merchantName,
            timestampLabel: 'Baru saja',
          ),
        ),
      ),
      CanonicalOrderStatus.processing => current.copyWith(
        canonicalStatus: CanonicalOrderStatus.packed,
        cancellationRequestPending: false,
        checkpoints: appendCheckpoint(
          current.checkpoints,
          ShipmentCheckpoint(
            title: 'Paket Sudah Dikemas & Siap Pick-up Kurir',
            location: current.merchantName,
            timestampLabel: 'Baru saja',
          ),
        ),
      ),
      CanonicalOrderStatus.packed => current.copyWith(
        canonicalStatus: CanonicalOrderStatus.delivering,
        courierDriverName: current.courierDriverName ?? 'Bambang Suryadi',
        courierDriverPhone: current.courierDriverPhone ?? '0813-4455-8899',
        trackingCode:
            current.trackingCode.startsWith('PACK-') ||
                current.trackingCode == 'MENUNGGU-BAYAR'
            ? 'SRV-TRK-${current.id.replaceAll(RegExp(r'[^0-9]'), '')}'
            : current.trackingCode,
        checkpoints: [
          ...current.checkpoints.where((c) => c.isCompleted),
          ShipmentCheckpoint(
            title: 'Kurir ${current.courier.label} Dalam Perjalanan',
            location: current.cityLabel,
            timestampLabel: 'Baru saja',
          ),
          ShipmentCheckpoint(
            title: 'Paket Tiba di Tujuan',
            location: current.addressStreet,
            timestampLabel: 'Dalam estimasi pengiriman',
            isCompleted: false,
          ),
        ],
      ),
      CanonicalOrderStatus.delivering => current.copyWith(
        canonicalStatus: CanonicalOrderStatus.delivered,
        deliveredAt: DateTime.now(),
        pod:
            current.pod ??
            MockProductOrders05aExtra.buildDeliveredPod(
              prefix: current.id,
              deliveredAtLabel: 'Baru saja',
              notes: 'Paket diterima dengan baik sesuai foto POD kurir.',
            ),
        checkpoints: appendCheckpoint(
          current.checkpoints,
          ShipmentCheckpoint(
            title: 'Barang Telah Tiba & Foto POD Diunggah',
            location: current.addressStreet,
            timestampLabel: 'Baru saja',
          ),
        ),
      ),
      _ => null,
    };
  }

  static String? resolveFeeBearingOrderId(
    CheckoutGroupModel checkout,
    List<ProductOrderModel> linked,
  ) {
    for (final order in linked) {
      if (order.customerServiceFee > 0 || order.customerPaymentFee > 0) {
        return order.id;
      }
    }
    for (final id in checkout.orderIds) {
      if (linked.any((o) => o.id == id)) return id;
    }
    return linked.isEmpty ? null : linked.first.id;
  }

  static ProductOrderModel? applyWarrantyClaim(
    ProductOrderModel current, {
    required String claimId,
    required String reason,
  }) {
    final trimmed = reason.trim();
    final eligible =
        current.canonicalStatus == CanonicalOrderStatus.delivered ||
        current.canonicalStatus == CanonicalOrderStatus.completed;
    if (trimmed.isEmpty || !eligible || current.warrantyClaimId != null) {
      return null;
    }
    return current.copyWith(
      warrantyClaimId: claimId,
      checkpoints: appendCheckpoint(
        current.checkpoints,
        ShipmentCheckpoint(
          title: 'Klaim Garansi Diajukan ($claimId)',
          location: 'SERVIO After-Sales',
          timestampLabel: 'Baru saja',
        ),
      ),
    );
  }

  static ProductOrderModel? applyOrderReview(
    ProductOrderModel current, {
    required int rating,
    String? comment,
    int? merchantRating,
    String? merchantReview,
    Map<String, int> itemRatings = const <String, int>{},
    Map<String, String> itemReviews = const <String, String>{},
    List<String> tags = const <String>[],
    List<String> photoLabels = const <String>[],
  }) {
    if (rating < 1 ||
        rating > 5 ||
        current.canonicalStatus != CanonicalOrderStatus.completed ||
        current.isReviewed) {
      return null;
    }
    final trimmedComment = comment?.trim();
    final trimmedMerchantReview = merchantReview?.trim();
    return current.copyWith(
      customerRating: rating,
      customerReview:
          (trimmedComment == null || trimmedComment.isEmpty)
              ? null
              : trimmedComment,
      customerMerchantRating: merchantRating?.clamp(1, 5) ?? rating,
      customerMerchantReview:
          (trimmedMerchantReview == null || trimmedMerchantReview.isEmpty)
              ? null
              : trimmedMerchantReview,
      customerItemRatings: Map<String, int>.unmodifiable(itemRatings),
      customerItemReviews: Map<String, String>.unmodifiable(itemReviews),
      customerReviewTags: List<String>.unmodifiable(tags),
      customerReviewPhotos: List<String>.unmodifiable(photoLabels.take(3)),
      customerReviewedAtLabel: 'Hari ini',
    );
  }

  /// Appends a completed [checkpoint] after stripping trailing pending placeholders.
  static List<ShipmentCheckpoint> appendCheckpoint(
    List<ShipmentCheckpoint> existing,
    ShipmentCheckpoint checkpoint,
  ) {
    return <ShipmentCheckpoint>[
      ...existing.where((c) => c.isCompleted),
      checkpoint,
    ];
  }
}
