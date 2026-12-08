import 'package:flutter_test/flutter_test.dart';
import 'package:servio_mobile/core/state/location_controller.dart';
import 'package:servio_mobile/data/mock/mock_account_features.dart';
import 'package:servio_mobile/features/account/controllers/account_hub_controller.dart';
import 'package:servio_mobile/features/after_sales/controllers/after_sales_controller.dart';
import 'package:servio_mobile/features/ai_diagnosis/controllers/ai_diagnosis_controller.dart';
import 'package:servio_mobile/features/chat/controllers/chat_controller.dart';
import 'package:servio_mobile/features/discovery/controllers/discovery_catalog_controller.dart';
import 'package:servio_mobile/features/notifications/controllers/customer_notification_controller.dart';
import 'package:servio_mobile/features/product_orders/controllers/product_order_controller.dart';
import 'package:servio_mobile/features/product_orders/services/order_barang_json_mappers.dart';
import 'package:servio_mobile/features/service_orders/controllers/service_order_controller.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/services/order_jasa_json_mappers.dart';
import 'package:servio_mobile/features/spay/controllers/spay_wallet_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('Production Section 2 clean defaults vs Section 3 / Worker mocks', () {
    test('customer backend-backed controllers start empty / Rp 0 without Section 2 dummy seeds', () {
      final location = LocationController();
      final catalog = DiscoveryCatalogController();
      final serviceOrders = ServiceOrderController();
      final productOrders = ProductOrderController();
      final spay = SPayWalletController();
      final notifications = CustomerNotificationController();
      final customerChat = ChatController();
      final ai = AiDiagnosisController();
      addTearDown(() {
        location.dispose();
        catalog.dispose();
        serviceOrders.dispose();
        productOrders.dispose();
        spay.dispose();
        notifications.dispose();
        customerChat.dispose();
        ai.dispose();
      });

      expect(location.savedAddresses, isEmpty);
      expect(catalog.categories, isEmpty);
      expect(catalog.services, isEmpty);
      expect(catalog.products, isEmpty);
      expect(catalog.providers, isEmpty);
      expect(catalog.merchants, isEmpty);
      expect(serviceOrders.orders, isEmpty);
      expect(serviceOrders.quotations, isEmpty);
      expect(serviceOrders.proofReviews, isEmpty);
      expect(productOrders.orders, isEmpty);
      expect(productOrders.checkouts, isEmpty);
      expect(spay.availableBalance, 0);
      expect(spay.withdrawalLocked, 0);
      expect(spay.refunds, isEmpty);
      expect(spay.movements, isEmpty);
      expect(spay.banks, isEmpty);
      expect(spay.withdrawals, isEmpty);
      expect(notifications.notifications, isEmpty);
      expect(customerChat.conversations, isEmpty);
      expect(ai.messages.where((m) => m.diagnosis != null), isEmpty);
    });

    test('AfterSalesController & AccountHubController zero Section 2 seeds while preserving Section 3 mocks', () {
      final afterSales = AfterSalesController();
      final account = AccountHubController();
      final workerChat = ChatController.forWorker();
      addTearDown(() {
        afterSales.dispose();
        account.dispose();
        workerChat.dispose();
      });

      // Section 2 backend-backed lists are cleanly empty
      expect(afterSales.allWarranties, isEmpty);
      expect(afterSales.cases, isEmpty);
      expect(afterSales.returns, isEmpty);
      expect(afterSales.reviews, isEmpty);
      expect(account.deviceSessions, isEmpty);
      expect(account.logbook, isEmpty);
      expect(account.favorites, isEmpty);
      expect(account.recommendations, isEmpty);

      // Section 3 non-backend features + FAQ + Worker portal remain active
      expect(afterSales.disputes, isNotEmpty);
      expect(account.maintenancePlans, isNotEmpty);
      expect(account.loyaltyWallet.coins, greaterThan(0));
      expect(MockAccountFeatures.createFaqItems(), isNotEmpty);
      expect(workerChat.conversations, isNotEmpty);
    });
  });

  group('Live 05B & 05A JSON mappers alignment', () {
    test('mapServiceOrder parses 05B statuses, sparepart sources, photos, evidences, symptoms, and obligations', () {
      expect(parseServiceSubStatus('PENDING_DIAGNOSIS_PAYMENT'), ServiceOrderSubStatus.diagnosisPending);
      expect(parseServiceSubStatus('PAID_WAITING_DISPATCH'), ServiceOrderSubStatus.unassigned);
      expect(parseServiceSubStatus('ASSIGNED_WAITING_WORKER'), ServiceOrderSubStatus.assignedPending);
      expect(parseServiceSubStatus('WORKER_ON_THE_WAY'), ServiceOrderSubStatus.workerOtw);
      expect(parseServiceSubStatus('DIAGNOSIS_IN_PROGRESS'), ServiceOrderSubStatus.diagnosing);
      expect(parseServiceSubStatus('DIAGNOSIS_SUBMITTED'), ServiceOrderSubStatus.waitingCustomerConsent);
      expect(parseServiceSubStatus('EXECUTION_IN_PROGRESS'), ServiceOrderSubStatus.executing);
      expect(parseServiceSubStatus('EXECUTION_PAID'), ServiceOrderSubStatus.awaitingCustomerConfirmation);
      expect(parseServiceSubStatus('WORKER_FINISHED'), ServiceOrderSubStatus.workFinished);

      expect(parseSparepartSource('SERVIO_MERCHANT'), SparepartSource.merchant05a);
      expect(parseSparepartSource('CUSTOMER_SUPPLIED'), SparepartSource.customerOwn);
      expect(parseSparepartSource('PROVIDER_SUPPLIED'), SparepartSource.provider);

      final mapped = mapServiceOrder(<String, dynamic>{
        'id': 'ord-live-1',
        'order_no': '#JSA-2026-999',
        'status': 'DIAGNOSIS_SUBMITTED',
        'service_offering_id': 'srv-1',
        'provider_org_id': 'prv-1',
        'provider_name': 'Bengkel Maju',
        'complaint_text': 'Unit tidak dingin',
        'symptoms': <String, dynamic>{'brand': 'Daikin Inverter'},
        'schedule': <String, dynamic>{'start_at': '2026-12-10T09:00:00Z'},
        'diagnosis_fee_idr': 50000,
        'payment_obligations': <Map<String, dynamic>>[
          <String, dynamic>{
            'purpose': 'DIAGNOSIS',
            'state': 'PAID',
          },
          <String, dynamic>{
            'purpose': 'SERVICE_EXECUTION',
            'state': 'OPEN',
            'payment_due_at': '2026-12-12T09:00:00Z',
            'attempts': <Map<String, dynamic>>[
              <String, dynamic>{'is_current': true, 'method': 'BCA_VA'},
            ],
          },
        ],
        'diagnosis': <String, dynamic>{
          'version_no': 2,
          'findings_summary': 'Kapasitor lemah',
          'root_cause': 'Tegangan tidak stabil',
          'diagnosis_photos': <String>['/uploads/diag-1.jpg'],
          'part_items': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 'p1',
              'part_name': 'Kapasitor 35uF',
              'source': 'CUSTOMER_SUPPLIED',
              'qty': 1,
              'unit_price_idr': 0,
            },
            <String, dynamic>{
              'id': 'p2',
              'part_name': 'Freon R32',
              'source': 'SERVIO_MERCHANT',
              'qty': 1,
              'unit_price_idr': 120000,
            },
          ],
        },
        'execution': <String, dynamic>{
          'proof_review_status': 'PENDING_REVIEW',
          'execution_notes': 'Pemasangan selesai rapi.',
          'test_result': 'Suhu output 12C normal',
          'evidences': <Map<String, dynamic>>[
            <String, dynamic>{'type': 'BEFORE', 'url': '/uploads/before.jpg'},
            <String, dynamic>{'type': 'AFTER', 'url': '/uploads/after.jpg'},
            <String, dynamic>{'type': 'TEST', 'url': '/uploads/test.jpg'},
          ],
        },
      });

      expect(mapped.brand, 'Daikin Inverter');
      expect(mapped.subStatus, ServiceOrderSubStatus.waitingCustomerConsent);
      expect(mapped.isSurveyPaid, isTrue);
      expect(mapped.isExecutionPaid, isFalse);
      expect(mapped.paymentMethod, ServicePaymentMethod.bcaVa);
      expect(mapped.diagnosis?.damagePhotoLabels, ['/uploads/diag-1.jpg']);
      expect(mapped.diagnosis?.spareparts[0].source, SparepartSource.customerOwn);
      expect(mapped.diagnosis?.spareparts[1].source, SparepartSource.merchant05a);
      expect(mapped.proof?.summary, 'Pemasangan selesai rapi.');
      expect(mapped.proof?.beforeLabels, ['/uploads/before.jpg']);
      expect(mapped.proof?.afterLabels, ['/uploads/after.jpg']);
      expect(mapped.proof?.testedParameters.single.value, '/uploads/test.jpg');

      final fallbackTestResult = mapServiceOrder(<String, dynamic>{
        'id': 'ord-live-2',
        'status': 'WORKER_FINISHED',
        'execution': <String, dynamic>{
          'execution_notes': 'Selesai',
          'test_result': 'Suhu output 12C normal',
        },
      });
      expect(
        fallbackTestResult.proof?.testedParameters.single.value,
        'Suhu output 12C normal',
      );
    });

    test('mapProductOrder maps 05A delivery proof_reference, recipient_name, and delivered_at into PodEvidence', () {
      final order = mapProductOrder(<String, dynamic>{
        'id': 'prd-live-1',
        'order_number': '#PRD-2026-999',
        'canonical_status': 'DELIVERED',
        'payment_status': 'PAID',
        'payment_channel': 'QRIS',
        'created_at': '2026-12-08T10:00:00Z',
        'merchant_id': 'mrc-1',
        'merchant_name': 'Toko Dingin',
        'delivery': <String, dynamic>{
          'proof_reference': '/storage/pod/pod-999.jpg',
          'recipient_name': 'Siti Aminah',
          'delivered_at': '2026-12-08T14:30:00Z',
        },
      });

      expect(order.pod, isNotNull);
      expect(order.pod!.recipientName, 'Siti Aminah');
      expect(order.pod!.photos.single.label, '/storage/pod/pod-999.jpg');
    });
  });
}
