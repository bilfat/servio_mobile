import 'package:servio_mobile/features/service_orders/models/product_order_summary_model.dart';

/// Canonical lifecycle states for `05A` product orders (`CUST-17`..`CUST-20`).
enum CanonicalOrderStatus {
  created,
  paymentPending,
  confirmed,
  processing,
  packed,
  delivering,
  delivered,
  completed,
  cancelled;

  String get code => switch (this) {
    created => 'CREATED',
    paymentPending => 'PAYMENT_PENDING',
    confirmed => 'CONFIRMED',
    processing => 'PROCESSING',
    packed => 'PACKED',
    delivering => 'DELIVERING',
    delivered => 'DELIVERED',
    completed => 'COMPLETED',
    cancelled => 'CANCELLED',
  };

  String get labelId => switch (this) {
    created => 'Pesanan Dibuat',
    paymentPending => 'Menunggu Pembayaran',
    confirmed => 'Pesanan Dikonfirmasi',
    processing => 'Sedang Diproses Toko',
    packed => 'Sudah Dikemas',
    delivering => 'Sedang Dikirim',
    delivered => 'Barang Telah Tiba',
    completed => 'Selesai',
    cancelled => 'Dibatalkan',
  };

  /// Zero-based timeline step index (`-1` when cancelled).
  int get stepIndex => switch (this) {
    created => 0,
    paymentPending => 1,
    confirmed => 2,
    processing => 3,
    packed => 4,
    delivering => 5,
    delivered => 6,
    completed => 7,
    cancelled => -1,
  };

  bool get isUnpaid => this == created || this == paymentPending;

  /// True for unpaid checkouts and `CONFIRMED` orders (100% direct S-Pay refund).
  bool get isCancellableDirectly =>
      this == created || this == paymentPending || this == confirmed;

  /// True when merchant approval (12h SLA) is required before cancellation.
  bool get requiresCancelRequest => this == processing;

  /// Maps canonical `05A` status to the `OrdersHubTab` (`CUST-12`) bucket.
  ProductOrderStatus toHubStatus({bool isReviewed = false}) => switch (this) {
    created || paymentPending => ProductOrderStatus.belumBayar,
    confirmed || processing || packed => ProductOrderStatus.diproses,
    delivering => ProductOrderStatus.dikirim,
    delivered => ProductOrderStatus.tiba,
    completed =>
      isReviewed ? ProductOrderStatus.selesai : ProductOrderStatus.penilaian,
    cancelled => ProductOrderStatus.batal,
  };
}

/// Payment status lifecycle for multi-merchant `05A` checkouts (`CUST-18`).
enum CheckoutPaymentStatus {
  pending,
  paid,
  expired,
  cancelled,
  failed;

  String get code => switch (this) {
    pending => 'PENDING',
    paid => 'PAID',
    expired => 'EXPIRED',
    cancelled => 'CANCELLED',
    failed => 'FAILED',
  };

  String get labelId => switch (this) {
    pending => 'Menunggu Pembayaran',
    paid => 'Sudah Dibayar',
    expired => 'Kedaluwarsa',
    cancelled => 'Dibatalkan',
    failed => 'Pembayaran Gagal',
  };

  bool get isTerminal => this != pending;
}

/// Supported delivery courier options for `05A` merchant shipments (`CUST-17`).
enum DeliveryCourierOption {
  merchantDelivery,
  gosend;

  String get code => switch (this) {
    merchantDelivery => 'MERCHANT_DELIVERY',
    gosend => 'GOSEND',
  };

  String get label => switch (this) {
    merchantDelivery => 'Kurir Toko SERVIO',
    gosend => 'GoSend Instant',
  };

  String get etaLabel => switch (this) {
    merchantDelivery => 'Estimasi 2-4 jam',
    gosend => 'Instan 45-90 menit',
  };
}

/// Active payment channels for `05A` product checkout (`CUST-17`, `CUST-18`).
enum ProductPaymentChannel {
  qris,
  vaBca,
  vaMandiri,
  vaBri,
  vaBni,
  vaPermata;

  String get code => switch (this) {
    qris => 'QRIS',
    vaBca => 'VA_BCA',
    vaMandiri => 'VA_MANDIRI',
    vaBri => 'VA_BRI',
    vaBni => 'VA_BNI',
    vaPermata => 'VA_PERMATA',
  };

  String get label => switch (this) {
    qris => 'QRIS',
    vaBca => 'BCA Virtual Account',
    vaMandiri => 'Mandiri Bill / VA',
    vaBri => 'BRI Virtual Account',
    vaBni => 'BNI Virtual Account',
    vaPermata => 'Permata Virtual Account',
  };

  bool get isVa => this != qris;

  bool get isMandiriBill => this == vaMandiri;

  int get gatewayFee => this == qris ? 1500 : 4000;
}
