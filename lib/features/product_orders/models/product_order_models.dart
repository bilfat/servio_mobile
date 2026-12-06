import 'package:servio_mobile/features/product_orders/models/product_order_enums.dart';
import 'package:servio_mobile/features/service_orders/models/product_order_summary_model.dart';

/// Chronological shipment manifest entry (`CUST-19`, `CUST-20`).
class ShipmentCheckpoint {
  const ShipmentCheckpoint({
    required this.title,
    required this.location,
    required this.timestampLabel,
    this.isCompleted = true,
  });

  final String title;
  final String location;
  final String timestampLabel;
  final bool isCompleted;

  ShipmentCheckpoint copyWith({
    String? title,
    String? location,
    String? timestampLabel,
    bool? isCompleted,
  }) {
    return ShipmentCheckpoint(
      title: title ?? this.title,
      location: location ?? this.location,
      timestampLabel: timestampLabel ?? this.timestampLabel,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

/// Single Proof of Delivery photo metadata item (up to 4 photos per POD).
class PodPhotoItem {
  const PodPhotoItem({
    required this.id,
    required this.label,
    required this.caption,
    required this.capturedAtLabel,
  });

  final String id;
  final String label;
  final String caption;
  final String capturedAtLabel;
}

/// Proof of Delivery evidence recorded by the courier on arrival.
class PodEvidence {
  const PodEvidence({
    required this.recipientName,
    required this.notes,
    required this.deliveredAtLabel,
    required this.photos,
  });

  final String recipientName;
  final String notes;
  final String deliveredAtLabel;
  final List<PodPhotoItem> photos;
}

/// Return / refund submission record for a delivered `05A` product order.
class ProductReturnRecord {
  const ProductReturnRecord({
    required this.id,
    required this.orderId,
    required this.itemProductIds,
    required this.returnQuantity,
    required this.chosenSolution,
    required this.reason,
    required this.description,
    required this.photoLabels,
    required this.status,
  });

  final String id;
  final String orderId;
  final List<String> itemProductIds;
  final int returnQuantity;
  final String chosenSolution; // 'REFUND' | 'REPLACEMENT'
  final String reason;
  final String description;
  final List<String> photoLabels;
  final String status;
}

/// Failed delivery attempt record displayed in shipment history (`CUST-20`).
class DeliveryAttemptModel {
  const DeliveryAttemptModel({
    required this.attemptNumber,
    required this.dateLabel,
    required this.reason,
    this.note,
  });

  final int attemptNumber;
  final String dateLabel;
  final String reason;
  final String? note;
}

/// Complete `05A` product order entity powering `CUST-19` and `CUST-20`.
class ProductOrderModel {
  const ProductOrderModel({
    required this.id,
    required this.orderNumber,
    required this.checkoutGroupId,
    required this.canonicalStatus,
    required this.paymentStatus,
    required this.paymentChannel,
    required this.createdAt,
    this.paymentDeadline,
    this.deliveredAt,
    this.orderedAtLabel = '',
    required this.merchantId,
    required this.merchantName,
    required this.courier,
    this.courierDriverName,
    this.courierDriverPhone,
    required this.trackingCode,
    this.trackingUrl,
    required this.shipmentId,
    this.failedAttempts = const <DeliveryAttemptModel>[],
    required this.distanceKm,
    required this.recipientName,
    required this.recipientPhone,
    required this.addressStreet,
    required this.cityLabel,
    this.merchantNote,
    required this.items,
    required this.itemsSubtotal,
    required this.shippingFee,
    required this.customerServiceFee,
    required this.customerPaymentFee,
    required this.customerTax,
    required this.totalAmount,
    this.refundStatus,
    this.refundAmount,
    this.pod,
    this.checkpoints = const <ShipmentCheckpoint>[],
    this.cancellationRequestPending = false,
    this.cancellationSlaNote,
    this.cancelReason,
    this.customerRating,
    this.customerReview,
    this.customerMerchantRating,
    this.customerMerchantReview,
    this.customerItemRatings = const <String, int>{},
    this.customerItemReviews = const <String, String>{},
    this.customerReviewTags = const <String>[],
    this.customerReviewPhotos = const <String>[],
    this.customerReviewedAtLabel,
    this.partnerReviewReply,
    this.partnerReviewReplyAtLabel,
    this.returnRecord,
    this.warrantyClaimId,
  });

  final String id;
  final String orderNumber;
  final String checkoutGroupId;
  final CanonicalOrderStatus canonicalStatus;
  final CheckoutPaymentStatus paymentStatus;
  final ProductPaymentChannel paymentChannel;
  final DateTime createdAt;
  final DateTime? paymentDeadline;
  final DateTime? deliveredAt;
  final String orderedAtLabel;
  final String merchantId;
  final String merchantName;
  final DeliveryCourierOption courier;
  final String? courierDriverName;
  final String? courierDriverPhone;
  final String trackingCode;
  final String? trackingUrl;
  final String shipmentId;
  final List<DeliveryAttemptModel> failedAttempts;
  final double distanceKm;
  final String recipientName;
  final String recipientPhone;
  final String addressStreet;
  final String cityLabel;
  final String? merchantNote;
  final List<ProductOrderLineSummary> items;
  final int itemsSubtotal;
  final int shippingFee;
  final int customerServiceFee;
  final int customerPaymentFee;
  final int customerTax;
  final int totalAmount;
  final String? refundStatus;
  final int? refundAmount;
  final PodEvidence? pod;
  final List<ShipmentCheckpoint> checkpoints;
  final bool cancellationRequestPending;
  final String? cancellationSlaNote;
  final String? cancelReason;
  final int? customerRating;
  final String? customerReview;
  final int? customerMerchantRating;
  final String? customerMerchantReview;
  final Map<String, int> customerItemRatings;
  final Map<String, String> customerItemReviews;
  final List<String> customerReviewTags;
  final List<String> customerReviewPhotos;
  final String? customerReviewedAtLabel;
  final String? partnerReviewReply;
  final String? partnerReviewReplyAtLabel;
  final ProductReturnRecord? returnRecord;
  final String? warrantyClaimId;

  bool get isReviewed => customerRating != null;

  String? get driverPhone => courierDriverPhone;

  bool get hasValidTrackingUrl =>
      trackingUrl != null && trackingUrl!.trim().startsWith('http');

  int get totalQuantity =>
      items.fold<int>(0, (sum, item) => sum + item.quantity);

  /// Converts this canonical `05A` order into the `OrdersHubTab` summary card model.
  ProductOrderSummaryModel toSummaryModel() {
    final fallbackLabel =
        '${createdAt.day.toString().padLeft(2, '0')}/'
        '${createdAt.month.toString().padLeft(2, '0')}/${createdAt.year}';
    return ProductOrderSummaryModel(
      id: id,
      orderNumber: orderNumber,
      status: canonicalStatus.toHubStatus(isReviewed: isReviewed),
      merchantId: merchantId,
      merchantName: merchantName,
      courierName: courier.label,
      trackingCode: trackingCode,
      items: items,
      shippingCost: shippingFee,
      totalAmount: totalAmount,
      orderedAtLabel: orderedAtLabel.isNotEmpty
          ? orderedAtLabel
          : fallbackLabel,
      customerRating: customerRating,
      customerReview: customerReview,
      partnerReviewReply: partnerReviewReply,
      partnerReviewReplyAtLabel: partnerReviewReplyAtLabel,
      paymentDeadline: paymentDeadline,
      cancellationRequestPending: cancellationRequestPending,
      podPhotoLabels:
          pod?.photos.map((p) => p.label).toList(growable: false) ??
          const <String>[],
    );
  }

  ProductOrderModel copyWith({
    CanonicalOrderStatus? canonicalStatus,
    CheckoutPaymentStatus? paymentStatus,
    ProductPaymentChannel? paymentChannel,
    DateTime? paymentDeadline,
    bool clearPaymentDeadline = false,
    DateTime? deliveredAt,
    String? trackingCode,
    String? trackingUrl,
    String? courierDriverName,
    String? courierDriverPhone,
    List<DeliveryAttemptModel>? failedAttempts,
    String? merchantNote,
    int? customerPaymentFee,
    int? totalAmount,
    String? refundStatus,
    int? refundAmount,
    PodEvidence? pod,
    List<ShipmentCheckpoint>? checkpoints,
    bool? cancellationRequestPending,
    String? cancellationSlaNote,
    String? cancelReason,
    int? customerRating,
    String? customerReview,
    int? customerMerchantRating,
    String? customerMerchantReview,
    Map<String, int>? customerItemRatings,
    Map<String, String>? customerItemReviews,
    List<String>? customerReviewTags,
    List<String>? customerReviewPhotos,
    String? customerReviewedAtLabel,
    String? partnerReviewReply,
    String? partnerReviewReplyAtLabel,
    ProductReturnRecord? returnRecord,
    String? warrantyClaimId,
  }) {
    return ProductOrderModel(
      id: id,
      orderNumber: orderNumber,
      checkoutGroupId: checkoutGroupId,
      canonicalStatus: canonicalStatus ?? this.canonicalStatus,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paymentChannel: paymentChannel ?? this.paymentChannel,
      createdAt: createdAt,
      paymentDeadline: clearPaymentDeadline
          ? null
          : (paymentDeadline ?? this.paymentDeadline),
      deliveredAt: deliveredAt ?? this.deliveredAt,
      orderedAtLabel: orderedAtLabel,
      merchantId: merchantId,
      merchantName: merchantName,
      courier: courier,
      courierDriverName: courierDriverName ?? this.courierDriverName,
      courierDriverPhone: courierDriverPhone ?? this.courierDriverPhone,
      trackingCode: trackingCode ?? this.trackingCode,
      trackingUrl: trackingUrl ?? this.trackingUrl,
      shipmentId: shipmentId,
      failedAttempts: failedAttempts ?? this.failedAttempts,
      distanceKm: distanceKm,
      recipientName: recipientName,
      recipientPhone: recipientPhone,
      addressStreet: addressStreet,
      cityLabel: cityLabel,
      merchantNote: merchantNote ?? this.merchantNote,
      items: items,
      itemsSubtotal: itemsSubtotal,
      shippingFee: shippingFee,
      customerServiceFee: customerServiceFee,
      customerPaymentFee: customerPaymentFee ?? this.customerPaymentFee,
      customerTax: customerTax,
      totalAmount: totalAmount ?? this.totalAmount,
      refundStatus: refundStatus ?? this.refundStatus,
      refundAmount: refundAmount ?? this.refundAmount,
      pod: pod ?? this.pod,
      checkpoints: checkpoints ?? this.checkpoints,
      cancellationRequestPending:
          cancellationRequestPending ?? this.cancellationRequestPending,
      cancellationSlaNote: cancellationSlaNote ?? this.cancellationSlaNote,
      cancelReason: cancelReason ?? this.cancelReason,
      customerRating: customerRating ?? this.customerRating,
      customerReview: customerReview ?? this.customerReview,
      customerMerchantRating:
          customerMerchantRating ?? this.customerMerchantRating,
      customerMerchantReview:
          customerMerchantReview ?? this.customerMerchantReview,
      customerItemRatings: customerItemRatings ?? this.customerItemRatings,
      customerItemReviews: customerItemReviews ?? this.customerItemReviews,
      customerReviewTags: customerReviewTags ?? this.customerReviewTags,
      customerReviewPhotos: customerReviewPhotos ?? this.customerReviewPhotos,
      customerReviewedAtLabel:
          customerReviewedAtLabel ?? this.customerReviewedAtLabel,
      partnerReviewReply: partnerReviewReply ?? this.partnerReviewReply,
      partnerReviewReplyAtLabel:
          partnerReviewReplyAtLabel ?? this.partnerReviewReplyAtLabel,
      returnRecord: returnRecord ?? this.returnRecord,
      warrantyClaimId: warrantyClaimId ?? this.warrantyClaimId,
    );
  }
}

/// Multi-merchant checkout group and payment intent model (`CUST-17`, `CUST-18`).
class CheckoutGroupModel {
  const CheckoutGroupModel({
    required this.id,
    required this.checkoutNumber,
    required this.paymentStatus,
    required this.paymentChannel,
    this.qrSeedVersion = 1,
    required this.createdAt,
    required this.checkoutDeadline,
    required this.channelDeadline,
    required this.orderIds,
    required this.itemsSubtotal,
    required this.shippingFee,
    required this.customerServiceFee,
    required this.customerPaymentFee,
    required this.customerTax,
    required this.totalAmount,
    required this.recipientName,
    required this.recipientPhone,
    required this.addressStreet,
    required this.cityLabel,
    this.cancelReason,
  });

  final String id;
  final String checkoutNumber;
  final CheckoutPaymentStatus paymentStatus;
  final ProductPaymentChannel paymentChannel;
  final int qrSeedVersion;
  final DateTime createdAt;
  final DateTime checkoutDeadline;
  final DateTime channelDeadline;
  final List<String> orderIds;
  final int itemsSubtotal;
  final int shippingFee;
  final int customerServiceFee;
  final int customerPaymentFee;
  final int customerTax;
  final int totalAmount;
  final String recipientName;
  final String recipientPhone;
  final String addressStreet;
  final String cityLabel;
  final String? cancelReason;

  CheckoutGroupModel copyWith({
    CheckoutPaymentStatus? paymentStatus,
    ProductPaymentChannel? paymentChannel,
    int? qrSeedVersion,
    DateTime? channelDeadline,
    int? customerPaymentFee,
    int? totalAmount,
    String? cancelReason,
  }) {
    return CheckoutGroupModel(
      id: id,
      checkoutNumber: checkoutNumber,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paymentChannel: paymentChannel ?? this.paymentChannel,
      qrSeedVersion: qrSeedVersion ?? this.qrSeedVersion,
      createdAt: createdAt,
      checkoutDeadline: checkoutDeadline,
      channelDeadline: channelDeadline ?? this.channelDeadline,
      orderIds: orderIds,
      itemsSubtotal: itemsSubtotal,
      shippingFee: shippingFee,
      customerServiceFee: customerServiceFee,
      customerPaymentFee: customerPaymentFee ?? this.customerPaymentFee,
      customerTax: customerTax,
      totalAmount: totalAmount ?? this.totalAmount,
      recipientName: recipientName,
      recipientPhone: recipientPhone,
      addressStreet: addressStreet,
      cityLabel: cityLabel,
      cancelReason: cancelReason ?? this.cancelReason,
    );
  }
}
