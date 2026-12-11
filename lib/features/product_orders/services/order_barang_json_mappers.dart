import '../../../core/network/api_config.dart';
import '../../../core/state/cart_controller.dart';
import '../models/product_order_enums.dart';
import '../models/product_order_models.dart';
import '../../service_orders/models/product_order_summary_model.dart';

/// Quote response returned by `POST /api/v1/order-barang/checkout-quotes`.
class CheckoutQuoteDto {
  const CheckoutQuoteDto({
    required this.itemsSubtotalIdr,
    required this.shippingFeeIdr,
    required this.customerServiceFeeIdr,
    required this.customerTaxIdr,
    required this.totalAmountIdr,
    this.merchantQuotes = const <Map<String, dynamic>>[],
  });

  final int itemsSubtotalIdr;
  final int shippingFeeIdr;
  final int customerServiceFeeIdr;
  final int customerTaxIdr;
  final int totalAmountIdr;
  final List<Map<String, dynamic>> merchantQuotes;
}

Map<String, dynamic> asJsonMap(dynamic raw) {
  if (raw is Map<String, dynamic>) {
    return raw;
  }
  if (raw is Map) {
    return Map<String, dynamic>.from(raw);
  }
  return const <String, dynamic>{};
}

List<Map<String, dynamic>> asJsonMapList(dynamic raw) {
  if (raw is! List) {
    return const <Map<String, dynamic>>[];
  }
  return raw
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList(growable: false);
}

int asInt(dynamic raw, [int fallback = 0]) {
  if (raw is int) return raw;
  if (raw is num) return raw.round();
  if (raw is String) return int.tryParse(raw.trim()) ?? fallback;
  return fallback;
}

double asDouble(dynamic raw, [double fallback = 0]) {
  if (raw is double) return raw;
  if (raw is num) return raw.toDouble();
  if (raw is String) return double.tryParse(raw.trim()) ?? fallback;
  return fallback;
}

DateTime? asDateTime(dynamic raw) {
  if (raw is DateTime) return raw;
  if (raw is String && raw.trim().isNotEmpty) {
    return DateTime.tryParse(raw.trim());
  }
  return null;
}

String formatReadableTimestamp(DateTime? dt) {
  if (dt == null) return '';
  final local = dt.toLocal();
  final d = local.day.toString().padLeft(2, '0');
  final m = local.month.toString().padLeft(2, '0');
  final h = local.hour.toString().padLeft(2, '0');
  final min = local.minute.toString().padLeft(2, '0');
  return '$d/$m/${local.year} $h:$min';
}

CanonicalOrderStatus parseCanonicalOrderStatus(String? raw) {
  switch ((raw ?? '').trim().toUpperCase()) {
    case 'CREATED':
      return CanonicalOrderStatus.created;
    case 'PAYMENT_PENDING':
      return CanonicalOrderStatus.paymentPending;
    case 'CONFIRMED':
      return CanonicalOrderStatus.confirmed;
    case 'PROCESSING':
      return CanonicalOrderStatus.processing;
    case 'PACKED':
      return CanonicalOrderStatus.packed;
    case 'DELIVERING':
      return CanonicalOrderStatus.delivering;
    case 'DELIVERED':
      return CanonicalOrderStatus.delivered;
    case 'COMPLETED':
      return CanonicalOrderStatus.completed;
    case 'CANCELLED':
      return CanonicalOrderStatus.cancelled;
    default:
      return CanonicalOrderStatus.paymentPending;
  }
}

CheckoutPaymentStatus parseCheckoutPaymentStatus(String? raw) {
  switch ((raw ?? '').trim().toUpperCase()) {
    case 'PAID':
    case 'SUCCEEDED':
      return CheckoutPaymentStatus.paid;
    case 'EXPIRED':
      return CheckoutPaymentStatus.expired;
    case 'CANCELLED':
      return CheckoutPaymentStatus.cancelled;
    case 'FAILED':
      return CheckoutPaymentStatus.failed;
    case 'PENDING':
    default:
      return CheckoutPaymentStatus.pending;
  }
}

ProductPaymentChannel parseProductPaymentChannel(String? raw) {
  switch ((raw ?? '').trim().toUpperCase()) {
    case 'VA_BCA':
    case 'BCA_VA':
      return ProductPaymentChannel.vaBca;
    case 'VA_MANDIRI':
    case 'MANDIRI_VA':
      return ProductPaymentChannel.vaMandiri;
    case 'VA_BRI':
    case 'BRI_VA':
      return ProductPaymentChannel.vaBri;
    case 'VA_BNI':
    case 'BNI_VA':
      return ProductPaymentChannel.vaBni;
    case 'VA_PERMATA':
    case 'PERMATA_VA':
      return ProductPaymentChannel.vaPermata;
    case 'QRIS':
    default:
      return ProductPaymentChannel.qris;
  }
}

DeliveryCourierOption parseDeliveryCourier(String? raw) {
  switch ((raw ?? '').trim().toUpperCase()) {
    case 'GOSEND':
    case 'GO_SEND':
      return DeliveryCourierOption.gosend;
    case 'MERCHANT_DELIVERY':
    default:
      return DeliveryCourierOption.merchantDelivery;
  }
}

({CartLineItem item, String backendItemId}) mapSingleCartItem(
  Map<String, dynamic> raw, {
  String fallbackMerchantId = '',
  String fallbackMerchantName = 'Toko Mitra SERVIO',
}) {
  final merchantId = (raw['merchant_org_id'] ?? raw['merchant_id'] ?? fallbackMerchantId)
      .toString();
  final merchantName =
      (raw['merchant_name'] ?? fallbackMerchantName).toString().trim();
  final stock = asInt(raw['stock_qty'] ?? raw['stock'], 99);
  final rawImageUrl =
      (raw['image_url'] ?? raw['product_image_url'] ?? raw['thumbnail'])
          ?.toString();
  final resolvedImageUrl = ApiConfig.resolveMediaUrl(
    rawImageUrl,
    baseUrl: ApiConfig.productBaseUrl,
  );
  final item = CartLineItem(
    productId: (raw['product_id'] ?? '').toString(),
    variantId: (raw['variant_id'] ?? raw['product_variant_id'] ?? 'default')
        .toString(),
    title: (raw['product_title'] ?? raw['name'] ?? raw['title'] ?? 'Produk SERVIO')
        .toString(),
    variantName: (raw['variant_name'] ?? 'Default').toString(),
    merchantId: merchantId,
    merchantName: merchantName.isEmpty ? 'Toko Mitra SERVIO' : merchantName,
    unitPrice: asInt(raw['unit_price_idr'] ?? raw['unit_price']),
    stock: stock <= 0 ? 1 : stock,
    quantity: asInt(raw['quantity'], 1),
    selected: (raw['selected'] as bool?) ?? true,
    imageUrl: resolvedImageUrl,
    relatedServiceId: raw['related_service_id']?.toString(),
    relatedServiceTitle: raw['related_service_title']?.toString(),
  );
  return (
    item: item,
    backendItemId: (raw['id'] ?? '').toString(),
  );
}

List<({CartLineItem item, String backendItemId})> mapCartEnvelope(dynamic rawData) {
  final dataMap = asJsonMap(rawData);
  final rawGroups = asJsonMapList(dataMap['groups']);
  final groups = rawGroups.isNotEmpty
      ? rawGroups
      : asJsonMapList(dataMap['merchants']);
  if (groups.isNotEmpty) {
    final result = <({CartLineItem item, String backendItemId})>[];
    for (final group in groups) {
      final merchantId = (group['merchant_org_id'] ?? group['merchant_id'] ?? '').toString();
      final merchantName = (group['merchant_name'] ?? 'Toko Mitra SERVIO').toString();
      for (final rawItem in asJsonMapList(group['items'])) {
        result.add(
          mapSingleCartItem(
            rawItem,
            fallbackMerchantId: merchantId,
            fallbackMerchantName: merchantName,
          ),
        );
      }
    }
    return result;
  }

  final directItems = asJsonMapList(dataMap['items'] ?? rawData);
  return directItems
      .map((item) => mapSingleCartItem(item))
      .toList(growable: false);
}

CheckoutQuoteDto mapCheckoutQuote(Map<String, dynamic> raw) {
  return CheckoutQuoteDto(
    itemsSubtotalIdr: asInt(raw['items_subtotal_idr']),
    shippingFeeIdr: asInt(raw['shipping_fee_idr'] ?? raw['shipping_total_idr']),
    customerServiceFeeIdr: asInt(raw['customer_service_fee_idr']),
    customerTaxIdr: asInt(raw['customer_tax_idr']),
    totalAmountIdr: asInt(raw['customer_total_idr'] ?? raw['total_amount_idr']),
    merchantQuotes: asJsonMapList(raw['merchant_quotes']),
  );
}

CheckoutGroupModel mapCheckoutGroup(Map<String, dynamic> raw) {
  final now = DateTime.now();
  final createdAt = asDateTime(raw['created_at']) ?? now;
  final checkoutDeadline =
      asDateTime(raw['checkout_deadline_at'] ?? raw['checkout_deadline']) ??
      createdAt.add(const Duration(minutes: 15));
  final channelDeadline =
      asDateTime(raw['channel_deadline_at'] ?? raw['channel_deadline']) ??
      createdAt.add(const Duration(minutes: 30));
  final ordersList = asJsonMapList(raw['orders']);
  final orderIds = ordersList
      .map((o) => (o['id'] ?? '').toString())
      .where((id) => id.isNotEmpty)
      .toList(growable: false);
  final addr = asJsonMap(raw['address_snapshot']);

  return CheckoutGroupModel(
    id: (raw['id'] ?? '').toString(),
    checkoutNumber: (raw['checkout_number'] ?? raw['id'] ?? '').toString(),
    paymentStatus: parseCheckoutPaymentStatus(
      (raw['payment_status_projection'] ?? raw['payment_status'])?.toString(),
    ),
    paymentChannel: parseProductPaymentChannel(
      (raw['payment_method'] ?? raw['payment_channel'])?.toString(),
    ),
    createdAt: createdAt,
    checkoutDeadline: checkoutDeadline,
    channelDeadline: channelDeadline,
    orderIds: orderIds.isNotEmpty
        ? orderIds
        : (raw['order_ids'] is List
            ? (raw['order_ids'] as List).map((e) => e.toString()).toList(growable: false)
            : const <String>[]),
    itemsSubtotal: asInt(raw['items_subtotal_idr']),
    shippingFee: asInt(raw['shipping_total_idr'] ?? raw['shipping_fee_idr']),
    customerServiceFee: asInt(raw['customer_service_fee_idr']),
    customerPaymentFee: asInt(raw['customer_payment_fee_idr']),
    customerTax: asInt(raw['customer_tax_idr']),
    totalAmount: asInt(raw['customer_total_idr']),
    recipientName: (addr['recipient_name'] ?? raw['recipient_name'] ?? 'Pelanggan SERVIO')
        .toString(),
    recipientPhone: (addr['phone'] ?? raw['recipient_phone'] ?? '-').toString(),
    addressStreet: (addr['street_address'] ?? raw['address_street'] ?? 'Alamat Utama')
        .toString(),
    cityLabel: (addr['city_name'] ?? addr['city'] ?? raw['city_label'] ?? 'Indonesia')
        .toString(),
    cancelReason: raw['cancel_reason']?.toString(),
  );
}

ProductOrderModel mapProductOrder(Map<String, dynamic> raw) {
  final delivery = asJsonMap(raw['delivery'] ?? raw['shipment']);
  final address = asJsonMap(raw['address_snapshot']);
  final createdAt = asDateTime(raw['created_at']) ?? DateTime.now();

  final items = asJsonMapList(raw['items']).map((item) {
    final itemId = item['id']?.toString().trim();
    return ProductOrderLineSummary(
      productId: (item['product_id'] ?? '').toString(),
      title: (item['product_title'] ?? item['title'] ?? 'Produk').toString(),
      variantName: (item['variant_name'] ?? 'Default').toString(),
      quantity: asInt(item['quantity'], 1),
      unitPrice: asInt(item['unit_price_idr'] ?? item['unit_price']),
      orderItemId: (itemId != null && itemId.isNotEmpty) ? itemId : null,
    );
  }).toList(growable: false);

  final checkpoints = asJsonMapList(delivery['events'] ?? delivery['checkpoints'])
      .map((event) {
        final occurredAt = asDateTime(event['occurred_at'] ?? event['created_at']);
        return ShipmentCheckpoint(
          title: (event['title'] ?? event['status'] ?? 'Pembaruan Pengiriman')
              .toString(),
          location: (event['location'] ?? address['city_name'] ?? 'Indonesia')
              .toString(),
          timestampLabel: (event['timestamp_label']?.toString().isNotEmpty == true)
              ? event['timestamp_label'].toString()
              : formatReadableTimestamp(occurredAt),
          isCompleted: (event['is_completed'] as bool?) ?? true,
        );
      })
      .toList(growable: false);

  final failedAttempts = asJsonMapList(delivery['failed_attempts']).map((att) {
    return DeliveryAttemptModel(
      attemptNumber: asInt(att['attempt_number'], 1),
      dateLabel: (att['date_label'] ?? att['attempted_at'] ?? '').toString(),
      reason: (att['reason'] ?? 'Kendala pengiriman').toString(),
    );
  }).toList(growable: false);

  PodEvidence? pod;
  final proofRef = (delivery['proof_reference'] ?? raw['proof_reference'] ?? '')
      .toString()
      .trim();
  final podRecipient = (delivery['recipient_name'] ??
          address['recipient_name'] ??
          raw['recipient_name'] ??
          '')
      .toString()
      .trim();
  final deliveredAtDt = asDateTime(
    delivery['delivered_at'] ?? raw['delivered_at'],
  );
  if (proofRef.isNotEmpty || deliveredAtDt != null) {
    final deliveredLabel = deliveredAtDt != null
        ? formatReadableTimestamp(deliveredAtDt)
        : 'Terkonfirmasi';
    pod = PodEvidence(
      recipientName: podRecipient.isNotEmpty ? podRecipient : 'Pelanggan SERVIO',
      notes: (delivery['delivery_notes'] ??
              raw['delivery_notes'] ??
              'Paket telah diterima oleh penerima.')
          .toString(),
      deliveredAtLabel: deliveredLabel,
      photos: proofRef.isNotEmpty
          ? <PodPhotoItem>[
              PodPhotoItem(
                id: 'pod-${raw['id'] ?? 'delivery'}',
                label: proofRef,
                caption: 'Bukti Serah Terima (POD)',
                capturedAtLabel: deliveredLabel,
              ),
            ]
          : const <PodPhotoItem>[],
    );
  }

  return ProductOrderModel(
    id: (raw['id'] ?? '').toString(),
    orderNumber: (raw['order_no'] ?? raw['order_number'] ?? raw['id'] ?? '').toString(),
    checkoutGroupId: (raw['checkout_group_id'] ?? '').toString(),
    canonicalStatus: parseCanonicalOrderStatus(raw['status']?.toString()),
    paymentStatus: parseCheckoutPaymentStatus(raw['payment_status']?.toString()),
    paymentChannel: parseProductPaymentChannel(
      (raw['payment_method'] ?? raw['payment_channel'])?.toString(),
    ),
    createdAt: createdAt,
    paymentDeadline: asDateTime(raw['payment_deadline_at'] ?? raw['payment_deadline']),
    deliveredAt: asDateTime(raw['delivered_at']),
    orderedAtLabel: (raw['ordered_at_label']?.toString().isNotEmpty == true)
        ? raw['ordered_at_label'].toString()
        : formatReadableTimestamp(createdAt),
    merchantId: (raw['merchant_org_id'] ?? raw['merchant_id'] ?? '').toString(),
    merchantName: (raw['merchant_name'] ?? 'Toko Mitra SERVIO').toString(),
    courier: parseDeliveryCourier(
      (delivery['courier_code'] ?? raw['courier_code'])?.toString(),
    ),
    courierDriverName: delivery['driver_name']?.toString(),
    courierDriverPhone: delivery['driver_phone']?.toString(),
    trackingCode: (delivery['tracking_code'] ?? raw['tracking_code'] ?? '-').toString(),
    trackingUrl: delivery['tracking_url']?.toString(),
    shipmentId: (delivery['id'] ?? raw['shipment_id'] ?? '').toString(),
    failedAttempts: failedAttempts,
    distanceKm: asDouble(delivery['distance_km'] ?? raw['distance_km']),
    recipientName:
        (address['recipient_name'] ?? raw['recipient_name'] ?? 'Pelanggan SERVIO')
            .toString(),
    recipientPhone: (address['phone'] ?? raw['recipient_phone'] ?? '-').toString(),
    addressStreet:
        (address['street_address'] ?? raw['address_street'] ?? 'Alamat Pengiriman')
            .toString(),
    cityLabel:
        (address['city_name'] ?? address['city'] ?? raw['city_label'] ?? 'Indonesia')
            .toString(),
    merchantNote: raw['merchant_note']?.toString(),
    items: items,
    itemsSubtotal: asInt(raw['items_subtotal_idr']),
    shippingFee: asInt(raw['shipping_fee_idr']),
    customerServiceFee: asInt(raw['customer_service_fee_idr']),
    customerPaymentFee: asInt(raw['customer_payment_fee_idr']),
    customerTax: asInt(raw['customer_tax_idr']),
    totalAmount: asInt(raw['customer_total_idr'] ?? raw['total_amount_idr']),
    refundStatus: raw['refund_status']?.toString(),
    refundAmount: raw['refund_amount_idr'] == null ? null : asInt(raw['refund_amount_idr']),
    checkpoints: checkpoints,
    pod: pod,
    cancellationRequestPending:
        (raw['cancellation_request_pending'] as bool?) ?? false,
    cancellationSlaNote: raw['cancellation_sla_note']?.toString(),
    cancelReason: raw['cancel_reason']?.toString(),
  );
}
