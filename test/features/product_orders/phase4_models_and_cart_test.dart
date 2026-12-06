import 'package:flutter_test/flutter_test.dart';
import 'package:servio_mobile/core/state/cart_controller.dart';
import 'package:servio_mobile/data/mock/mock_product_orders_05a.dart';
import 'package:servio_mobile/data/mock/mock_service_cycle_docs.dart';
import 'package:servio_mobile/data/mock/mock_spay_wallet.dart';
import 'package:servio_mobile/features/product_orders/models/product_order_enums.dart';
import 'package:servio_mobile/features/product_orders/models/product_order_models.dart';
import 'package:servio_mobile/features/service_orders/models/product_order_summary_model.dart';
import 'package:servio_mobile/features/spay/models/spay_models.dart';

void main() {
  group('CartController Phase 4 extensions', () {
    test('preserves empty initial state and supports relatedService metadata', () {
      final cart = CartController();
      addTearDown(cart.dispose);

      expect(cart.items, isEmpty);
      expect(cart.groupedByMerchant, isEmpty);
      expect(cart.selectedItems, isEmpty);
      expect(cart.isAllSelected, isFalse);

      cart.addItem(
        productId: 'prd-freon-r32',
        variantId: 'var-r32-800g',
        title: 'Freon R32 Eco Refrigerant Murni 99.9%',
        variantName: 'Kaleng 800g',
        merchantId: 'mrc-sentra-hvac',
        merchantName: 'Sentra Sparepart HVAC',
        unitPrice: 135000,
        stock: 16,
        relatedServiceId: 'srv-cuci-ac',
        relatedServiceTitle: 'Cuci AC & Cek Freon',
      );

      expect(cart.items.single.relatedServiceId, 'srv-cuci-ac');
      expect(cart.items.single.relatedServiceTitle, 'Cuci AC & Cek Freon');
    });

    test('groups items by merchant, selects per store/all, and clears checked out items only', () {
      final cart = CartController();
      addTearDown(cart.dispose);

      cart.addItem(
        productId: 'prd-freon-r32',
        variantId: 'var-r32-800g',
        title: 'Freon R32',
        variantName: '800g',
        merchantId: 'mrc-sentra-hvac',
        merchantName: 'Sentra Sparepart HVAC',
        unitPrice: 135000,
        stock: 10,
        quantity: 2,
      );
      cart.addItem(
        productId: 'prd-filter-ac',
        variantId: 'var-flt-std',
        title: 'Filter AC',
        variantName: 'Standar',
        merchantId: 'mrc-sentra-hvac',
        merchantName: 'Sentra Sparepart HVAC',
        unitPrice: 75000,
        stock: 10,
        quantity: 1,
      );
      cart.addItem(
        productId: 'prd-mcb-schneider',
        variantId: 'var-mcb-16a',
        title: 'MCB 16A',
        variantName: '16A',
        merchantId: 'mrc-elektro-part',
        merchantName: 'ElektroPart Nusantara',
        unitPrice: 78000,
        stock: 10,
        quantity: 1,
      );

      expect(cart.isAllSelected, isTrue);
      expect(cart.selectedItems.length, 3);
      expect(cart.groupedByMerchant.length, 2);

      final hvacGroup = cart.groupedByMerchant.first;
      expect(hvacGroup, isA<CartStoreGroup>());
      expect(hvacGroup.merchantId, 'mrc-sentra-hvac');
      expect(hvacGroup.merchantName, 'Sentra Sparepart HVAC');
      expect(hvacGroup.items.length, 2);
      expect(hvacGroup.allSelected, isTrue);
      expect(hvacGroup.subtotal, 2 * 135000 + 75000);

      // Unselect merchant 1
      cart.selectMerchant('mrc-sentra-hvac', false);
      expect(cart.isMerchantSelected('mrc-sentra-hvac'), isFalse);
      expect(cart.isMerchantSelected('mrc-elektro-part'), isTrue);
      expect(cart.isAllSelected, isFalse);
      expect(cart.selectedItems.length, 1);
      expect(cart.groupedByMerchant.first.subtotal, 0);

      // Clear only checked out items (ElektroPart), keeping Sentra HVAC items
      cart.clearCheckedOutItems();
      expect(cart.items.length, 2);
      expect(
        cart.items.every((item) => item.merchantId == 'mrc-sentra-hvac'),
        isTrue,
      );

      // Select all again
      cart.selectAll(true);
      expect(cart.isAllSelected, isTrue);
      expect(cart.selectedItems.length, 2);
    });
  });

  group('05A Enums & Models', () {
    test('CanonicalOrderStatus enforces step indices, cancellation rules, and hub mapping', () {
      expect(CanonicalOrderStatus.values.length, 9);
      expect(CanonicalOrderStatus.created.code, 'CREATED');
      expect(CanonicalOrderStatus.paymentPending.code, 'PAYMENT_PENDING');
      expect(CanonicalOrderStatus.confirmed.code, 'CONFIRMED');
      expect(CanonicalOrderStatus.processing.code, 'PROCESSING');
      expect(CanonicalOrderStatus.packed.code, 'PACKED');
      expect(CanonicalOrderStatus.delivering.code, 'DELIVERING');
      expect(CanonicalOrderStatus.delivered.code, 'DELIVERED');
      expect(CanonicalOrderStatus.completed.code, 'COMPLETED');
      expect(CanonicalOrderStatus.cancelled.code, 'CANCELLED');

      expect(CanonicalOrderStatus.created.stepIndex, 0);
      expect(CanonicalOrderStatus.completed.stepIndex, 7);
      expect(CanonicalOrderStatus.cancelled.stepIndex, -1);

      expect(CanonicalOrderStatus.paymentPending.isCancellableDirectly, isTrue);
      expect(CanonicalOrderStatus.confirmed.isCancellableDirectly, isTrue);
      expect(CanonicalOrderStatus.processing.isCancellableDirectly, isFalse);
      expect(CanonicalOrderStatus.processing.requiresCancelRequest, isTrue);
      expect(CanonicalOrderStatus.packed.isCancellableDirectly, isFalse);
      expect(CanonicalOrderStatus.packed.requiresCancelRequest, isFalse);

      expect(
        CanonicalOrderStatus.paymentPending.toHubStatus(),
        ProductOrderStatus.belumBayar,
      );
      expect(
        CanonicalOrderStatus.processing.toHubStatus(),
        ProductOrderStatus.diproses,
      );
      expect(
        CanonicalOrderStatus.delivering.toHubStatus(),
        ProductOrderStatus.dikirim,
      );
      expect(
        CanonicalOrderStatus.delivered.toHubStatus(),
        ProductOrderStatus.tiba,
      );
      expect(
        CanonicalOrderStatus.completed.toHubStatus(isReviewed: false),
        ProductOrderStatus.penilaian,
      );
      expect(
        CanonicalOrderStatus.completed.toHubStatus(isReviewed: true),
        ProductOrderStatus.selesai,
      );
      expect(
        CanonicalOrderStatus.cancelled.toHubStatus(),
        ProductOrderStatus.batal,
      );
    });

    test('CheckoutPaymentStatus, DeliveryCourierOption & ProductPaymentChannel expose metadata', () {
      expect(CheckoutPaymentStatus.pending.isTerminal, isFalse);
      expect(CheckoutPaymentStatus.paid.isTerminal, isTrue);
      expect(CheckoutPaymentStatus.expired.isTerminal, isTrue);
      expect(CheckoutPaymentStatus.cancelled.isTerminal, isTrue);
      expect(CheckoutPaymentStatus.failed.isTerminal, isTrue);

      expect(
        DeliveryCourierOption.merchantDelivery.label,
        'Kurir Toko SERVIO',
      );
      expect(DeliveryCourierOption.gosend.label, 'GoSend Instant');

      expect(ProductPaymentChannel.qris.isVa, isFalse);
      expect(ProductPaymentChannel.qris.isMandiriBill, isFalse);
      expect(ProductPaymentChannel.vaBca.isVa, isTrue);
      expect(ProductPaymentChannel.vaMandiri.isMandiriBill, isTrue);
      expect(ProductPaymentChannel.values.length, 6);
    });

    test('ProductOrderModel, CheckoutGroupModel & ProductReturnRecord support copyWith and POD', () {
      final orders = MockProductOrders05a.createInitialOrders();
      final order202 = orders.firstWhere((o) => o.id == 'prd-ord-202');
      const returnRec = ProductReturnRecord(
        id: 'ret-204',
        orderId: 'prd-ord-204',
        itemProductIds: ['prd-oli-mesin'],
        returnQuantity: 1,
        chosenSolution: 'REFUND',
        reason: 'Segel kemasan rusak',
        description: 'Bagian tutup galon rembes saat paket dibuka.',
        photoLabels: ['ret_1.jpg'],
        status: 'SUBMITTED',
      );
      final updatedOrder = order202.copyWith(
        canonicalStatus: CanonicalOrderStatus.packed,
        returnRecord: returnRec,
      );
      expect(updatedOrder.canonicalStatus, CanonicalOrderStatus.packed);
      expect(updatedOrder.returnRecord?.chosenSolution, 'REFUND');
      expect(updatedOrder.totalQuantity, 2);

      final chk201 = MockProductOrders05a.createInitialCheckouts().firstWhere(
        (c) => c.id == 'chk-201',
      );
      final updatedChk = chk201.copyWith(
        paymentStatus: CheckoutPaymentStatus.paid,
        paymentChannel: ProductPaymentChannel.vaBca,
        qrSeedVersion: 2,
      );
      expect(updatedChk, isA<CheckoutGroupModel>());
      expect(updatedChk.paymentStatus, CheckoutPaymentStatus.paid);
      expect(updatedChk.paymentChannel, ProductPaymentChannel.vaBca);
      expect(updatedChk.qrSeedVersion, 2);
    });
  });

  group('MockProductOrders05a alignment & fidelity', () {
    test('seeds prd-ord-201..207 aligned 100% with MockServiceCycleDocs', () {
      final orders = MockProductOrders05a.createInitialOrders();
      final docsSummaries = MockServiceCycleDocs.createInitialProductOrders();

      expect(orders.length, docsSummaries.length);
      for (var i = 0; i < docsSummaries.length; i++) {
        final expected = docsSummaries[i];
        final actual = orders[i].toSummaryModel();
        expect(actual.id, expected.id);
        expect(actual.orderNumber, expected.orderNumber);
        expect(actual.status, expected.status);
        expect(actual.merchantId, expected.merchantId);
        expect(actual.merchantName, expected.merchantName);
        expect(actual.courierName, expected.courierName);
        expect(actual.trackingCode, expected.trackingCode);
        expect(actual.shippingCost, expected.shippingCost);
        expect(actual.totalAmount, expected.totalAmount);
        expect(actual.items.length, expected.items.length);
        expect(actual.customerRating, expected.customerRating);
      }

      // prd-ord-204 (delivered) has 4 POD photos & checkpoints
      final deliveredOrder = orders.firstWhere((o) => o.id == 'prd-ord-204');
      expect(deliveredOrder.canonicalStatus, CanonicalOrderStatus.delivered);
      expect(deliveredOrder.pod, isNotNull);
      expect(deliveredOrder.pod!.photos.length, 4);
      expect(deliveredOrder.checkpoints, isNotEmpty);

      // Checkouts include pending chk-201 plus expired/failed samples
      final checkouts = MockProductOrders05a.createInitialCheckouts();
      expect(
        checkouts.any(
          (c) =>
              c.id == 'chk-201' &&
              c.paymentStatus == CheckoutPaymentStatus.pending,
        ),
        isTrue,
      );
      expect(
        checkouts.any(
          (c) => c.paymentStatus == CheckoutPaymentStatus.expired,
        ),
        isTrue,
      );
      expect(
        checkouts.any(
          (c) => c.paymentStatus == CheckoutPaymentStatus.failed,
        ),
        isTrue,
      );
    });
  });

  group('SPay Models & MockSpayWallet', () {
    test('seeds realistic Indonesian refund-only S-Pay wallet dataset', () {
      expect(MockSpayWallet.initialAvailableBalance, greaterThanOrEqualTo(250000));
      expect(MockSpayWallet.initialWithdrawalLocked, 50000);

      final refunds = MockSpayWallet.createInitialRefunds();
      final movements = MockSpayWallet.createInitialMovements();
      final banks = MockSpayWallet.createInitialBanks();
      final withdrawals = MockSpayWallet.createInitialWithdrawals();

      expect(
        refunds.any((r) => r.source == SPayRefundSource.afterSales07),
        isTrue,
      );
      expect(
        refunds.any((r) => r.source == SPayRefundSource.orderCancellation),
        isTrue,
      );
      expect(
        refunds.any((r) => r.status == SPayRefundStatus.pending),
        isTrue,
      );
      expect(
        movements.any((m) => m.type == SPayMovementType.creditRefund),
        isTrue,
      );
      expect(
        movements.any((m) => m.type == SPayMovementType.debitWithdrawal),
        isTrue,
      );
      expect(movements.first.balanceAfter, greaterThan(0));

      expect(
        banks.any((b) => b.verificationStatus == BankVerificationStatus.verified),
        isTrue,
      );
      expect(
        banks.any(
          (b) => b.verificationStatus == BankVerificationStatus.pendingVerification,
        ),
        isTrue,
      );
      expect(withdrawals.length, inInclusiveRange(1, 3));
      expect(SupportedBank.values.length, 7);

      final verifiedBank = banks.firstWhere(
        (b) => b.verificationStatus == BankVerificationStatus.verified,
      );
      expect(verifiedBank.maskedAccountNumber, '•••• 7890');

      final creditMov = movements.firstWhere(
        (m) => m.type == SPayMovementType.creditRefund,
      );
      final debitMov = movements.firstWhere(
        (m) => m.type == SPayMovementType.debitWithdrawal,
      );
      expect(creditMov.signedAmount, greaterThan(0));
      expect(debitMov.signedAmount, lessThan(0));

      const quote = WithdrawalQuoteModel(
        bankDestinationId: 'bnk-bca-1',
        grossAmount: 50000,
        transferFee: 2500,
        netAmount: 47500,
      );
      expect(quote.netAmount, 47500);
      expect(
        withdrawals.first.copyWith(status: WithdrawalStatus.succeeded).status,
        WithdrawalStatus.succeeded,
      );
    });
  });
}
