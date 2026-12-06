import 'package:servio_mobile/core/state/cart_controller.dart';
import 'package:servio_mobile/core/utils/distance_calculator.dart';
import 'package:servio_mobile/data/mock/mock_providers_merchants.dart';
import 'package:servio_mobile/features/product_orders/models/product_order_enums.dart';
import 'package:servio_mobile/features/product_orders/models/product_order_models.dart';
import 'package:servio_mobile/features/service_orders/models/product_order_summary_model.dart';

/// Calculated distance and courier shipping fee for a merchant checkout group.
class MerchantShippingQuote {
  const MerchantShippingQuote({
    required this.distanceKm,
    required this.shippingFee,
  });

  final double distanceKm;
  final int shippingFee;
}

/// Output bundle created when converting selected cart items into a checkout.
class CheckoutBuildResult {
  const CheckoutBuildResult({required this.checkout, required this.orders});

  final CheckoutGroupModel checkout;
  final List<ProductOrderModel> orders;
}

/// Fee calculation and multi-merchant checkout builder for `05A` (`CUST-17`).
class ProductCheckoutBuilder {
  const ProductCheckoutBuilder._();

  static const int customerServiceFee = 3000;
  static const int qrisPaymentFee = 0;
  static const int vaPaymentFee = 2500;

  static int paymentFeeForChannel(ProductPaymentChannel channel) =>
      channel == ProductPaymentChannel.qris ? qrisPaymentFee : vaPaymentFee;

  static int taxForServiceFee(int serviceFee) => (serviceFee * 0.11).round();

  /// Computes realistic distance-tiered shipping fee from merchant coordinates.
  static MerchantShippingQuote computeMerchantShippingQuote({
    required String merchantId,
    required DeliveryCourierOption courier,
    required double customerLatitude,
    required double customerLongitude,
  }) {
    final merchant = MockProvidersMerchants.findMerchantById(merchantId);
    final rawKm = merchant == null
        ? 3.5
        : DistanceCalculator.calculateKm(
            customerLatitude,
            customerLongitude,
            merchant.latitude,
            merchant.longitude,
          );
    final distanceKm = ((rawKm * 10).round() / 10.0).clamp(0.5, 100.0);
    final extraKm = distanceKm > 3.0 ? (distanceKm - 3.0).ceil() : 0;

    final fee = switch (courier) {
      DeliveryCourierOption.merchantDelivery =>
        (10000 + extraKm * 2000).clamp(10000, 45000),
      DeliveryCourierOption.gosend =>
        (18000 + extraKm * 2500).clamp(18000, 65000),
    };
    return MerchantShippingQuote(distanceKm: distanceKm, shippingFee: fee);
  }

  /// Builds a multi-merchant [CheckoutGroupModel] and linked [ProductOrderModel] list.
  static CheckoutBuildResult? buildFromCart({
    required List<CartLineItem> selectedItems,
    required int checkoutSequence,
    required int Function() nextOrderSequence,
    required String recipientName,
    required String recipientPhone,
    required String addressStreet,
    required String cityLabel,
    required double customerLatitude,
    required double customerLongitude,
    required ProductPaymentChannel paymentChannel,
    required Map<String, DeliveryCourierOption> courierByMerchant,
    required Map<String, String> merchantNotes,
  }) {
    final name = recipientName.trim();
    final phoneDigits = recipientPhone.replaceAll(RegExp(r'\D'), '');
    final street = addressStreet.trim();
    if (selectedItems.isEmpty ||
        name.isEmpty ||
        phoneDigits.length < 8 ||
        street.isEmpty) {
      return null;
    }

    final grouped = <String, List<CartLineItem>>{};
    for (final item in selectedItems) {
      grouped.putIfAbsent(item.merchantId, () => <CartLineItem>[]).add(item);
    }

    final now = DateTime.now();
    final checkoutId = 'chk-$checkoutSequence';
    final checkoutDeadline = now.add(const Duration(hours: 6));
    final channelDeadline = now.add(const Duration(minutes: 15));
    final paymentFee = paymentFeeForChannel(paymentChannel);
    final tax = taxForServiceFee(customerServiceFee);

    final createdOrders = <ProductOrderModel>[];
    var totalItemsSubtotal = 0;
    var totalShippingFee = 0;

    var groupIndex = 0;
    for (final entry in grouped.entries) {
      final merchantItems = entry.value;
      final merchantId = entry.key;
      final courier =
          courierByMerchant[merchantId] ??
          DeliveryCourierOption.merchantDelivery;
      final quote = computeMerchantShippingQuote(
        merchantId: merchantId,
        courier: courier,
        customerLatitude: customerLatitude,
        customerLongitude: customerLongitude,
      );

      final itemsSubtotal = merchantItems.fold<int>(
        0,
        (sum, item) => sum + item.lineTotal,
      );
      final isPrimaryGroup = groupIndex == 0;
      final orderServiceFee = isPrimaryGroup ? customerServiceFee : 0;
      final orderPaymentFee = isPrimaryGroup ? paymentFee : 0;
      final orderTax = isPrimaryGroup ? tax : 0;
      final orderTotal =
          itemsSubtotal +
          quote.shippingFee +
          orderServiceFee +
          orderPaymentFee +
          orderTax;

      totalItemsSubtotal += itemsSubtotal;
      totalShippingFee += quote.shippingFee;

      final seq = nextOrderSequence();
      final note = merchantNotes[merchantId]?.trim();

      createdOrders.add(
        ProductOrderModel(
          id: 'prd-ord-$seq',
          orderNumber: '#PRD-2026-$seq',
          checkoutGroupId: checkoutId,
          canonicalStatus: CanonicalOrderStatus.paymentPending,
          paymentStatus: CheckoutPaymentStatus.pending,
          paymentChannel: paymentChannel,
          createdAt: now,
          paymentDeadline: checkoutDeadline,
          orderedAtLabel: 'Baru saja',
          merchantId: merchantId,
          merchantName: merchantItems.first.merchantName,
          courier: courier,
          trackingCode: 'MENUNGGU-BAYAR',
          shipmentId: 'shp-$seq',
          distanceKm: quote.distanceKm,
          recipientName: name,
          recipientPhone: recipientPhone.trim(),
          addressStreet: street,
          cityLabel: cityLabel.trim(),
          merchantNote: (note == null || note.isEmpty) ? null : note,
          items: merchantItems
              .map(
                (i) => ProductOrderLineSummary(
                  productId: i.productId,
                  title: i.title,
                  variantName: i.variantName,
                  quantity: i.quantity,
                  unitPrice: i.unitPrice,
                ),
              )
              .toList(growable: false),
          itemsSubtotal: itemsSubtotal,
          shippingFee: quote.shippingFee,
          customerServiceFee: orderServiceFee,
          customerPaymentFee: orderPaymentFee,
          customerTax: orderTax,
          totalAmount: orderTotal,
          checkpoints: [
            ShipmentCheckpoint(
              title: 'Pesanan Dibuat & Menunggu Pembayaran',
              location: cityLabel.trim(),
              timestampLabel: 'Baru saja',
            ),
          ],
        ),
      );
      groupIndex++;
    }

    final grandTotal =
        totalItemsSubtotal +
        totalShippingFee +
        customerServiceFee +
        paymentFee +
        tax;

    final checkout = CheckoutGroupModel(
      id: checkoutId,
      checkoutNumber: 'CHK-2026-$checkoutSequence',
      paymentStatus: CheckoutPaymentStatus.pending,
      paymentChannel: paymentChannel,
      createdAt: now,
      checkoutDeadline: checkoutDeadline,
      channelDeadline: channelDeadline,
      orderIds: createdOrders.map((o) => o.id).toList(growable: false),
      itemsSubtotal: totalItemsSubtotal,
      shippingFee: totalShippingFee,
      customerServiceFee: customerServiceFee,
      customerPaymentFee: paymentFee,
      customerTax: tax,
      totalAmount: grandTotal,
      recipientName: name,
      recipientPhone: recipientPhone.trim(),
      addressStreet: street,
      cityLabel: cityLabel.trim(),
    );

    return CheckoutBuildResult(checkout: checkout, orders: createdOrders);
  }
}
