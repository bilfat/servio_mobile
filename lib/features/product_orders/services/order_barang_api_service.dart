import 'package:http/http.dart' as http;

import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/network/token_storage.dart';
import '../../../core/state/cart_controller.dart';
import '../models/product_order_enums.dart';
import '../models/product_order_models.dart';
import 'order_barang_json_mappers.dart';

/// Client for SERVIO Order Barang Service (`05A`, port `:8005`).
class OrderBarangApiService {
  OrderBarangApiService({
    ApiClient? client,
    http.Client? httpClient,
    TokenStorage? tokenStorage,
    String? baseUrl,
  }) : _client =
           client ??
           ApiClient(httpClient: httpClient, tokenStorage: tokenStorage),
       _baseUrl = _normalizeBaseUrl(baseUrl ?? ApiConfig.orderBarangBaseUrl);

  static String _normalizeBaseUrl(String raw) {
    final cleaned = raw.trim().replaceFirst(RegExp(r'/+$'), '');
    return cleaned.endsWith('/order-barang')
        ? cleaned
        : '$cleaned/order-barang';
  }

  final ApiClient _client;
  final String _baseUrl;
  int _idempotencySeq = 0;

  String _nextKey(String prefix) {
    _idempotencySeq += 1;
    return 'mob-05a-$prefix-${DateTime.now().microsecondsSinceEpoch}-$_idempotencySeq';
  }

  /// Closes the underlying HTTP client when owned by this service.
  void close() => _client.close();

  /// Fetches the customer's grouped cart from `GET /cart`.
  Future<List<({CartLineItem item, String backendItemId})>> fetchCart() async {
    final response = await _client.get('$_baseUrl/cart');
    return mapCartEnvelope(response['data']);
  }

  /// Adds an item to cart via `POST /cart/items`.
  Future<({CartLineItem item, String backendItemId})> addCartItem({
    required String productId,
    required String variantId,
    required int quantity,
    String? merchantOrgId,
  }) async {
    final response = await _client.post(
      '$_baseUrl/cart/items',
      body: <String, dynamic>{
        'product_id': productId,
        'variant_id': variantId,
        'quantity': quantity,
        if (merchantOrgId != null && merchantOrgId.isNotEmpty)
          'merchant_org_id': merchantOrgId,
      },
      idempotencyKey: _nextKey('cart-add'),
    );
    return mapSingleCartItem(
      asJsonMap(response['data']),
      fallbackMerchantId: merchantOrgId ?? '',
    );
  }

  /// Updates cart item quantity via `PATCH /cart/items/{id}`.
  Future<void> updateCartItem(String itemId, int quantity) async {
    await _client.patch(
      '$_baseUrl/cart/items/$itemId',
      body: <String, dynamic>{'quantity': quantity},
      idempotencyKey: _nextKey('cart-upd'),
    );
  }

  /// Removes a cart item via `DELETE /cart/items/{id}`.
  Future<void> removeCartItem(String itemId) async {
    await _client.delete(
      '$_baseUrl/cart/items/$itemId',
      idempotencyKey: _nextKey('cart-del'),
    );
  }

  /// Requests a checkout quote via `POST /checkout-quotes`.
  Future<CheckoutQuoteDto> quoteCheckout({
    required String addressId,
    List<String>? cartItemIds,
    Map<String, dynamic>? buyNowItem,
    Map<String, String>? merchantNotes,
  }) async {
    final response = await _client.post(
      '$_baseUrl/checkout-quotes',
      body: <String, dynamic>{
        'address_id': addressId,
        if (cartItemIds != null && cartItemIds.isNotEmpty)
          'cart_item_ids': cartItemIds,
        if (buyNowItem != null) 'buy_now_item': buyNowItem,
        if (merchantNotes != null && merchantNotes.isNotEmpty)
          'merchant_notes': merchantNotes,
      },
    );
    return mapCheckoutQuote(asJsonMap(response['data']));
  }

  /// Creates a checkout group and child merchant orders via `POST /checkouts`.
  Future<({CheckoutGroupModel checkout, List<ProductOrderModel> orders})>
  createCheckout({
    required String addressId,
    List<String>? cartItemIds,
    Map<String, dynamic>? buyNowItem,
    Map<String, String>? merchantNotes,
  }) async {
    final response = await _client.post(
      '$_baseUrl/checkouts',
      body: <String, dynamic>{
        'address_id': addressId,
        if (cartItemIds != null && cartItemIds.isNotEmpty)
          'cart_item_ids': cartItemIds,
        if (buyNowItem != null) 'buy_now_item': buyNowItem,
        if (merchantNotes != null && merchantNotes.isNotEmpty)
          'merchant_notes': merchantNotes,
      },
      idempotencyKey: _nextKey('chk'),
    );
    final data = asJsonMap(response['data']);
    final checkout = mapCheckoutGroup(data);
    final orders = asJsonMapList(data['orders'])
        .map(mapProductOrder)
        .toList(growable: false);
    return (checkout: checkout, orders: orders);
  }

  /// Creates or rotates a payment intent for [checkoutGroupId].
  Future<
    ({
      String? financePaymentId,
      ProductPaymentChannel channel,
      CheckoutPaymentStatus status,
      String? qrString,
      String? vaNumber,
      DateTime? expiresAt,
    })
  >
  createPaymentIntent({
    required String checkoutGroupId,
    required String method,
    bool forceRefresh = false,
  }) async {
    final response = await _client.post(
      '$_baseUrl/checkouts/$checkoutGroupId/payment-intents',
      body: <String, dynamic>{
        'method': method,
        if (forceRefresh) 'force_refresh': true,
      },
      idempotencyKey: _nextKey('pay-intent'),
    );
    final data = asJsonMap(response['data']);
    final instruction = asJsonMap(data['payment_instruction']);
    return (
      financePaymentId: data['finance_payment_id']?.toString(),
      channel: parseProductPaymentChannel(
        (data['method'] ?? data['channel_code'] ?? method).toString(),
      ),
      status: parseCheckoutPaymentStatus(data['status']?.toString()),
      qrString: (instruction['qr_string'] ?? data['qr_string'])?.toString(),
      vaNumber:
          (instruction['va_number'] ??
                  instruction['bill_key'] ??
                  data['va_number'])
              ?.toString(),
      expiresAt: asDateTime(data['expires_at'] ?? data['expired_at']),
    );
  }

  /// Fetches checkout status projection via `GET /checkouts/{id}`.
  Future<CheckoutGroupModel?> fetchCheckout(String checkoutGroupId) async {
    final response = await _client.get('$_baseUrl/checkouts/$checkoutGroupId');
    final data = asJsonMap(response['data']);
    if (data.isEmpty) return null;
    return mapCheckoutGroup(data);
  }

  /// Fetches active payment instruction state for [checkoutGroupId].
  Future<Map<String, dynamic>> fetchCheckoutPayment(
    String checkoutGroupId,
  ) async {
    final response = await _client.get(
      '$_baseUrl/checkouts/$checkoutGroupId/payment',
    );
    return asJsonMap(response['data']);
  }

  /// Cancels an unpaid checkout group via `POST /checkouts/{id}/cancel-unpaid`.
  Future<void> cancelUnpaidCheckout(
    String checkoutGroupId, {
    String? reason,
  }) async {
    await _client.post(
      '$_baseUrl/checkouts/$checkoutGroupId/cancel-unpaid',
      body: <String, dynamic>{
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
      idempotencyKey: _nextKey('chk-cancel'),
    );
  }

  /// Fetches customer product orders via `GET /orders`.
  Future<List<ProductOrderModel>> fetchOrders({
    String? tab,
    int perPage = 30,
  }) async {
    final response = await _client.get(
      '$_baseUrl/orders',
      queryParameters: <String, String>{
        'per_page': '$perPage',
        if (tab != null && tab.trim().isNotEmpty) 'tab': tab.trim(),
      },
    );
    final rawData = response['data'];
    final List<Map<String, dynamic>> rows;
    if (rawData is Map) {
      rows = asJsonMapList(rawData['data'] ?? rawData['items']);
    } else {
      rows = asJsonMapList(rawData);
    }
    return rows.map(mapProductOrder).toList(growable: false);
  }

  /// Fetches a single order detail via `GET /orders/{id}`.
  Future<ProductOrderModel> fetchOrderDetail(String orderId) async {
    final response = await _client.get('$_baseUrl/orders/$orderId');
    return mapProductOrder(asJsonMap(response['data']));
  }

  /// Confirms delivery receipt via `POST /orders/{id}/confirm-received`.
  Future<ProductOrderModel> confirmReceived(String orderId) async {
    final response = await _client.post(
      '$_baseUrl/orders/$orderId/confirm-received',
      body: const <String, dynamic>{},
      idempotencyKey: _nextKey('confirm'),
    );
    return mapProductOrder(asJsonMap(response['data']));
  }

  /// Cancels an order directly before packing via `POST /orders/{id}/cancel`.
  Future<ProductOrderModel> cancelOrder(
    String orderId, {
    required String reasonCode,
    String? note,
  }) async {
    final response = await _client.post(
      '$_baseUrl/orders/$orderId/cancel',
      body: <String, dynamic>{
        'reason_code': reasonCode,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
      idempotencyKey: _nextKey('ord-cancel'),
    );
    return mapProductOrder(asJsonMap(response['data']));
  }

  /// Submits a merchant cancellation request via `POST /orders/{id}/cancellation-requests`.
  Future<void> requestCancellation(
    String orderId, {
    required String reasonCode,
    String? note,
  }) async {
    await _client.post(
      '$_baseUrl/orders/$orderId/cancellation-requests',
      body: <String, dynamic>{
        'reason_code': reasonCode,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
      idempotencyKey: _nextKey('cancel-req'),
    );
  }
}
