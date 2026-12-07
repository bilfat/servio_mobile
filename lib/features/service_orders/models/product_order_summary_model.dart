/// Canonical status tabs for the `Pesanan Barang` (`05A`) domain in `/orders`.
enum ProductOrderStatus {
  belumBayar,
  diproses,
  dikirim,
  tiba,
  selesai,
  batal,
  penilaian;

  String get code => switch (this) {
    belumBayar => 'BELUM_BAYAR',
    diproses => 'DIPROSES',
    dikirim => 'DIKIRIM',
    tiba => 'TIBA',
    selesai => 'SELESAI',
    batal => 'BATAL',
    penilaian => 'PENILAIAN',
  };

  String get labelId => switch (this) {
    belumBayar => 'Belum Bayar',
    diproses => 'Diproses',
    dikirim => 'Dikirim',
    tiba => 'Tiba',
    selesai => 'Selesai',
    batal => 'Batal',
    penilaian => 'Penilaian',
  };
}

/// Compact line item summary inside a [ProductOrderSummaryModel].
class ProductOrderLineSummary {
  const ProductOrderLineSummary({
    required this.productId,
    required this.title,
    required this.variantName,
    required this.quantity,
    required this.unitPrice,
    this.orderItemId,
  });

  final String productId;
  final String title;
  final String variantName;
  final int quantity;
  final int unitPrice;
  final String? orderItemId;

  int get lineTotal => quantity * unitPrice;
}

/// Summary card model for `Pesanan Barang` tab in `OrdersHubScreen` (`CUST-12`).
class ProductOrderSummaryModel {
  const ProductOrderSummaryModel({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.merchantId,
    required this.merchantName,
    required this.courierName,
    required this.trackingCode,
    required this.items,
    required this.shippingCost,
    required this.totalAmount,
    required this.orderedAtLabel,
    this.customerRating,
    this.customerReview,
    this.partnerReviewReply,
    this.partnerReviewReplyAtLabel,
    this.paymentDeadline,
    this.cancellationRequestPending = false,
    this.podPhotoLabels = const <String>[],
  });

  final String id;
  final String orderNumber;
  final ProductOrderStatus status;
  final String merchantId;
  final String merchantName;
  final String courierName;
  final String trackingCode;
  final List<ProductOrderLineSummary> items;
  final int shippingCost;
  final int totalAmount;
  final String orderedAtLabel;
  final int? customerRating;
  final String? customerReview;
  final String? partnerReviewReply;
  final String? partnerReviewReplyAtLabel;
  final DateTime? paymentDeadline;
  final bool cancellationRequestPending;
  final List<String> podPhotoLabels;

  bool get isReviewed => customerRating != null;

  int get totalQuantity =>
      items.fold<int>(0, (sum, item) => sum + item.quantity);

  ProductOrderSummaryModel copyWith({
    ProductOrderStatus? status,
    int? customerRating,
    String? customerReview,
    String? partnerReviewReply,
    String? partnerReviewReplyAtLabel,
    DateTime? paymentDeadline,
    bool? cancellationRequestPending,
    List<String>? podPhotoLabels,
  }) {
    return ProductOrderSummaryModel(
      id: id,
      orderNumber: orderNumber,
      status: status ?? this.status,
      merchantId: merchantId,
      merchantName: merchantName,
      courierName: courierName,
      trackingCode: trackingCode,
      items: items,
      shippingCost: shippingCost,
      totalAmount: totalAmount,
      orderedAtLabel: orderedAtLabel,
      customerRating: customerRating ?? this.customerRating,
      customerReview: customerReview ?? this.customerReview,
      partnerReviewReply: partnerReviewReply ?? this.partnerReviewReply,
      partnerReviewReplyAtLabel:
          partnerReviewReplyAtLabel ?? this.partnerReviewReplyAtLabel,
      paymentDeadline: paymentDeadline ?? this.paymentDeadline,
      cancellationRequestPending:
          cancellationRequestPending ?? this.cancellationRequestPending,
      podPhotoLabels: podPhotoLabels ?? this.podPhotoLabels,
    );
  }
}
