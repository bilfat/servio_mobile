import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/features/product_orders/models/product_order_enums.dart';
import 'package:servio_mobile/features/product_orders/services/order_barang_api_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'servio_auth_bearer_token': 'cust_05a_token',
    });
  });

  test('cart CRUD sends Bearer auth and Idempotency-Key and maps grouped items', () async {
    final requests = <http.Request>[];
    final mockClient = MockClient((req) async {
      requests.add(req);
      if (req.method == 'GET' && req.url.path.endsWith('/cart')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'code': 'CART_LOADED',
            'data': {
              'groups': [
                {
                  'merchant_org_id': 'mrc-1',
                  'merchant_name': 'Sentra Sparepart',
                  'items': [
                    {
                      'id': 'cart-item-1',
                      'product_id': 'prd-1',
                      'variant_id': 'var-1',
                      'product_title': 'Freon R32',
                      'variant_name': '800g',
                      'unit_price_idr': 145000,
                      'stock_qty': 10,
                      'quantity': 2,
                    },
                  ],
                },
              ],
            },
          }),
          200,
        );
      }
      if (req.method == 'POST' && req.url.path.endsWith('/cart/items')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'code': 'CART_ITEM_ADDED',
            'data': {
              'id': 'cart-item-2',
              'product_id': 'prd-2',
              'variant_id': 'var-2',
              'merchant_org_id': 'mrc-1',
              'merchant_name': 'Sentra Sparepart',
              'product_title': 'Filter AC',
              'variant_name': 'Standard',
              'unit_price_idr': 75000,
              'stock_qty': 5,
              'quantity': 1,
            },
          }),
          201,
        );
      }
      if (req.method == 'PATCH' && req.url.path.endsWith('/cart/items/cart-item-1')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {'id': 'cart-item-1', 'quantity': 3},
          }),
          200,
        );
      }
      return http.Response(jsonEncode({'success': true, 'data': {}}), 200);
    });

    final tokenStorage = TokenStorage();
    final apiClient = ApiClient(
      tokenStorage: tokenStorage,
      httpClient: mockClient,
    );
    final service = OrderBarangApiService(
      client: apiClient,
      baseUrl: 'http://127.0.0.1:8005/api/v1',
    );

    final cart = await service.fetchCart();
    expect(cart, hasLength(1));
    expect(cart.first.backendItemId, 'cart-item-1');
    expect(cart.first.item.title, 'Freon R32');
    expect(cart.first.item.quantity, 2);

    final added = await service.addCartItem(
      productId: 'prd-2',
      variantId: 'var-2',
      quantity: 1,
      merchantOrgId: 'mrc-1',
    );
    expect(added.backendItemId, 'cart-item-2');
    expect(added.item.unitPrice, 75000);

    await service.updateCartItem('cart-item-1', 3);
    await service.removeCartItem('cart-item-1');

    expect(requests.length, 4);
    expect(requests[0].url.path, '/api/v1/order-barang/cart');
    expect(requests[0].headers['Authorization'], 'Bearer cust_05a_token');
    expect(requests[1].headers['Idempotency-Key'], isNotEmpty);
  });

  test('checkout quote, createCheckout, payment-intent, orders & confirmReceived map envelopes', () async {
    final mockClient = MockClient((req) async {
      final path = req.url.path;
      if (path.endsWith('/checkout-quotes')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items_subtotal_idr': 145000,
              'shipping_fee_idr': 15000,
              'customer_service_fee_idr': 2000,
              'customer_tax_idr': 16000,
              'customer_total_idr': 178000,
              'merchant_quotes': const [],
            },
          }),
          200,
        );
      }
      if (path.endsWith('/checkouts')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 'chk-live-1',
              'checkout_number': 'CHK-2026-001',
              'payment_status_projection': 'PENDING',
              'customer_total_idr': 178000,
              'items_subtotal_idr': 145000,
              'shipping_total_idr': 15000,
              'customer_service_fee_idr': 2000,
              'customer_payment_fee_idr': 1500,
              'customer_tax_idr': 16000,
              'orders': [
                {
                  'id': 'ord-live-05a-1',
                  'order_no': 'ORD-2026-001',
                  'checkout_group_id': 'chk-live-1',
                  'status': 'PAYMENT_PENDING',
                  'payment_status': 'PENDING',
                  'merchant_org_id': 'mrc-1',
                  'merchant_name': 'Sentra Sparepart',
                  'items': [
                    {
                      'id': 'oi-1',
                      'product_id': 'prd-1',
                      'variant_id': 'var-1',
                      'product_title': 'Freon R32',
                      'variant_name': '800g',
                      'unit_price_idr': 145000,
                      'quantity': 1,
                    },
                  ],
                  'delivery': {
                    'id': 'shp-live-1',
                    'courier_code': 'GOSEND',
                    'tracking_code': 'GS-LIVE-999',
                    'distance_km': 4.5,
                    'events': [
                      {
                        'title': 'Menunggu Pembayaran',
                        'location': 'Jakarta Selatan',
                        'occurred_at': '2026-12-07T10:00:00Z',
                      },
                    ],
                  },
                },
              ],
            },
          }),
          201,
        );
      }
      if (path.endsWith('/checkouts/chk-live-1/payment-intents')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'finance_payment_id': 'pay-live-1',
              'method': 'QRIS',
              'channel_code': 'QRIS',
              'status': 'PENDING',
              'qr_string': '000201010212SERVIOQR',
            },
          }),
          201,
        );
      }
      if (path.endsWith('/orders')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'data': [
                {
                  'id': 'ord-live-05a-1',
                  'order_no': 'ORD-2026-001',
                  'status': 'DELIVERING',
                  'payment_status': 'PAID',
                  'merchant_org_id': 'mrc-1',
                  'merchant_name': 'Sentra Sparepart',
                  'customer_total_idr': 178000,
                  'items': const [],
                },
              ],
            },
          }),
          200,
        );
      }
      if (path.endsWith('/orders/ord-live-05a-1/confirm-received')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 'ord-live-05a-1',
              'order_no': 'ORD-2026-001',
              'status': 'COMPLETED',
              'payment_status': 'PAID',
              'items': const [],
            },
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    final service = OrderBarangApiService(
      client: ApiClient(
        tokenStorage: TokenStorage(),
        httpClient: mockClient,
      ),
      baseUrl: 'http://127.0.0.1:8005/api/v1',
    );

    final quote = await service.quoteCheckout(addressId: 'addr-1');
    expect(quote.totalAmountIdr, 178000);

    final created = await service.createCheckout(addressId: 'addr-1');
    expect(created.checkout.id, 'chk-live-1');
    expect(created.orders.single.orderNumber, 'ORD-2026-001');
    expect(created.orders.single.courier, DeliveryCourierOption.gosend);
    expect(created.orders.single.checkpoints.single.title, 'Menunggu Pembayaran');

    final intent = await service.createPaymentIntent(
      checkoutGroupId: 'chk-live-1',
      method: 'QRIS',
    );
    expect(intent.financePaymentId, 'pay-live-1');
    expect(intent.qrString, '000201010212SERVIOQR');

    final orders = await service.fetchOrders();
    expect(orders.single.canonicalStatus, CanonicalOrderStatus.delivering);

    final completed = await service.confirmReceived('ord-live-05a-1');
    expect(completed.canonicalStatus, CanonicalOrderStatus.completed);
  });
}
