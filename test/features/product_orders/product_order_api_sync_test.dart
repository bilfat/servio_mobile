import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/core/state/cart_controller.dart';
import 'package:servio_mobile/features/product_orders/controllers/product_order_controller.dart';
import 'package:servio_mobile/features/product_orders/models/product_order_enums.dart';
import 'package:servio_mobile/features/product_orders/services/order_barang_api_service.dart';
import 'package:servio_mobile/features/spay/services/finance_api_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'servio_auth_bearer_token': 'cust_sync_token',
    });
  });

  test('CartController syncFromRemote populates backend items and tracks backend IDs', () async {
    final mockClient = MockClient((req) async {
      if (req.method == 'GET' && req.url.path.endsWith('/cart')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'groups': [
                {
                  'merchant_org_id': 'mrc-1',
                  'merchant_name': 'Sentra Sparepart',
                  'items': [
                    {
                      'id': 'ci-live-1',
                      'product_id': 'prd-1',
                      'variant_id': 'var-1',
                      'product_title': 'Freon R32',
                      'variant_name': '800g',
                      'unit_price_idr': 145000,
                      'stock_qty': 8,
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
      return http.Response('{}', 404);
    });

    final cart = CartController(
      apiService: OrderBarangApiService(
        client: ApiClient(tokenStorage: TokenStorage(), httpClient: mockClient),
        baseUrl: 'http://127.0.0.1:8005/api/v1',
      ),
      canUseRemote: () => true,
    );

    await cart.syncFromRemote();
    expect(cart.items, hasLength(1));
    expect(cart.items.first.title, 'Freon R32');
    expect(cart.selectedBackendItemIds, ['ci-live-1']);
  });

  test('ProductOrderController executes live checkout, payment sync, order fetch, and confirmReceived', () async {
    final mock05a = MockClient((req) async {
      final path = req.url.path;
      if (req.method == 'POST' && path.endsWith('/checkouts')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 'chk-remote-1',
              'checkout_number': 'CHK-REM-1',
              'payment_status_projection': 'PENDING',
              'customer_total_idr': 160000,
              'items_subtotal_idr': 145000,
              'shipping_total_idr': 15000,
              'customer_service_fee_idr': 0,
              'customer_payment_fee_idr': 1500,
              'customer_tax_idr': 0,
              'orders': [
                {
                  'id': 'ord-remote-1',
                  'order_no': 'ORD-REM-1',
                  'checkout_group_id': 'chk-remote-1',
                  'status': 'PAYMENT_PENDING',
                  'payment_status': 'PENDING',
                  'merchant_org_id': 'mrc-1',
                  'merchant_name': 'Sentra Sparepart',
                  'customer_total_idr': 160000,
                  'items': const [],
                },
              ],
            },
          }),
          201,
        );
      }
      if (req.method == 'POST' && path.endsWith('/checkouts/chk-remote-1/payment-intents')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'finance_payment_id': 'pay-fin-99',
              'method': 'QRIS',
              'status': 'PENDING',
              'qr_string': '000201REMQR',
            },
          }),
          201,
        );
      }
      if (req.method == 'GET' && path.endsWith('/orders')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'data': [
                {
                  'id': 'ord-remote-1',
                  'order_no': 'ORD-REM-1',
                  'checkout_group_id': 'chk-remote-1',
                  'status': 'DELIVERED',
                  'payment_status': 'PAID',
                  'merchant_org_id': 'mrc-1',
                  'merchant_name': 'Sentra Sparepart',
                  'customer_total_idr': 160000,
                  'items': const [],
                },
              ],
            },
          }),
          200,
        );
      }
      if (req.method == 'POST' && path.endsWith('/orders/ord-remote-1/confirm-received')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 'ord-remote-1',
              'order_no': 'ORD-REM-1',
              'checkout_group_id': 'chk-remote-1',
              'status': 'COMPLETED',
              'payment_status': 'PAID',
              'merchant_org_id': 'mrc-1',
              'merchant_name': 'Sentra Sparepart',
              'customer_total_idr': 160000,
              'items': const [],
            },
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    final mockFinance = MockClient((req) async {
      if (req.url.path.endsWith('/payments/pay-fin-99/sync-status')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'payment_id': 'pay-fin-99',
              'status': 'PAID',
              'method': 'QRIS',
              'channel_code': 'QRIS',
              'amount_idr': 160000,
              'base_amount_idr': 158500,
              'gateway_fee_idr': 1500,
              'synced': true,
            },
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    final cart = CartController()
      ..addItem(
        productId: 'prd-1',
        variantId: 'var-1',
        title: 'Freon R32',
        variantName: '800g',
        merchantId: 'mrc-1',
        merchantName: 'Sentra Sparepart',
        unitPrice: 145000,
        stock: 8,
      );

    final orderController = ProductOrderController(
      apiService: OrderBarangApiService(
        client: ApiClient(tokenStorage: TokenStorage(), httpClient: mock05a),
        baseUrl: 'http://127.0.0.1:8005/api/v1',
      ),
      financeApiService: FinanceApiService(
        client: ApiClient(tokenStorage: TokenStorage(), httpClient: mockFinance),
        baseUrl: 'http://127.0.0.1:8006/api/v1',
      ),
      canUseRemote: () => true,
      initialOrders: const [],
      initialCheckouts: const [],
    );

    final checkout = await orderController.createCheckoutRemote(
      cartController: cart,
      addressId: 'addr-1',
      recipientName: 'Ahmad',
      recipientPhone: '081234',
      addressStreet: 'Jl. Kemang 1',
      cityLabel: 'Jakarta Selatan',
      paymentChannel: ProductPaymentChannel.qris,
    );
    expect(checkout?.id, 'chk-remote-1');
    expect(orderController.paymentIntentFor('chk-remote-1')?.financePaymentId, 'pay-fin-99');
    expect(cart.items, isEmpty);

    final paid = await orderController.verifyCheckoutPaymentRemote('chk-remote-1');
    expect(paid?.paymentStatus, CheckoutPaymentStatus.paid);
    expect(orderController.findOrderById('ord-remote-1')?.canonicalStatus, CanonicalOrderStatus.delivered);

    final completed = await orderController.confirmDeliveredRemote('ord-remote-1');
    expect(completed?.canonicalStatus, CanonicalOrderStatus.completed);
  });

  test('CartController awaits pending addItem before syncFromRemote and maps :8005 merchants + image_url', () async {
    final addCompleter = Completer<void>();
    var storedRemote = false;
    final mockClient = MockClient((req) async {
      if (req.method == 'POST' && req.url.path.endsWith('/cart/items')) {
        await addCompleter.future;
        storedRemote = true;
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 'ci-saved-1',
              'product_id': 'prd-10',
              'variant_id': 'var-10',
              'merchant_org_id': 'mrc-10',
              'quantity': 1,
            },
          }),
          201,
        );
      }
      if (req.method == 'GET' && req.url.path.endsWith('/cart')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'cart_id': 'cart-10',
              'merchants': storedRemote
                  ? [
                      {
                        'merchant_org_id': 'mrc-10',
                        'merchant_name': 'Glodok Teknik',
                        'items': [
                          {
                            'id': 'ci-saved-1',
                            'product_id': 'prd-10',
                            'variant_id': 'var-10',
                            'name': 'Kapasitor AC 35uF',
                            'variant_name': 'Original',
                            'image_url': '/api/v1/product-media/med-10',
                            'unit_price_idr': 85000,
                            'stock_qty': 12,
                            'quantity': 1,
                          },
                        ],
                      },
                    ]
                  : <Object>[],
            },
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    final cart = CartController(
      apiService: OrderBarangApiService(
        client: ApiClient(tokenStorage: TokenStorage(), httpClient: mockClient),
        baseUrl: 'http://127.0.0.1:8005/api/v1',
      ),
      canUseRemote: () => true,
    );

    cart.addItem(
      productId: 'prd-10',
      variantId: 'var-10',
      title: 'Kapasitor AC 35uF',
      variantName: 'Original',
      merchantId: 'mrc-10',
      merchantName: 'Glodok Teknik',
      unitPrice: 85000,
      stock: 12,
    );

    // Simulate CartScreen.initState firing syncFromRemote before POST /cart/items finishes
    final syncFuture = cart.syncFromRemote();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    addCompleter.complete();
    await syncFuture;

    expect(cart.items, hasLength(1));
    expect(cart.items.single.title, 'Kapasitor AC 35uF');
    expect(
      cart.items.single.imageUrl,
      endsWith(':8003/api/v1/product-media/med-10'),
    );
    expect(cart.selectedBackendItemIds, ['ci-saved-1']);
  });
}
