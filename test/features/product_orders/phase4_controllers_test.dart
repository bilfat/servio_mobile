import 'package:flutter_test/flutter_test.dart';
import 'package:servio_mobile/core/state/cart_controller.dart';
import 'package:servio_mobile/data/mock/mock_spay_wallet.dart';
import 'package:servio_mobile/features/product_orders/controllers/product_order_controller.dart';
import 'package:servio_mobile/features/product_orders/models/product_order_enums.dart';
import 'package:servio_mobile/features/service_orders/models/product_order_summary_model.dart';
import 'package:servio_mobile/features/spay/controllers/spay_wallet_controller.dart';
import 'package:servio_mobile/features/spay/models/spay_models.dart';

void main() {
  group('SPayWalletController (Refund-Only Ledger & 2-Stage Withdrawals)', () {
    late SPayWalletController wallet;

    setUp(() {
      wallet = SPayWalletController();
    });

    tearDown(() {
      wallet.dispose();
    });

    test('seeds initial mock balances, pending refund total, and verified banks', () {
      expect(wallet.availableBalance, MockSpayWallet.initialAvailableBalance);
      expect(wallet.withdrawalLocked, MockSpayWallet.initialWithdrawalLocked);
      expect(wallet.pendingRefundTotal, 150000);
      expect(wallet.refunds.length, 4);
      expect(wallet.movements.length, 3);
      expect(wallet.banks.length, 2);
      expect(wallet.verifiedBanks.length, 1);
      expect(wallet.withdrawals.length, 2);
      expect(() => wallet.refunds.clear(), throwsUnsupportedError);
      expect(() => wallet.movements.clear(), throwsUnsupportedError);
      expect(() => wallet.banks.clear(), throwsUnsupportedError);
      expect(() => wallet.withdrawals.clear(), throwsUnsupportedError);
    });

    test('creditRefund rejects non-positive amounts and handles succeeded vs pending', () {
      final invalid = wallet.creditRefund(
        amount: 0,
        source: SPayRefundSource.orderCancellation,
        referenceId: 'prd-ord-x',
        title: 'Invalid',
      );
      expect(invalid, isNull);
      expect(wallet.availableBalance, MockSpayWallet.initialAvailableBalance);

      final pending = wallet.creditRefund(
        amount: 45000,
        source: SPayRefundSource.afterSales07,
        referenceId: 'prd-ord-204',
        title: 'Retur Pending #PRD-2026-204',
        status: SPayRefundStatus.pending,
      );
      expect(pending, isNotNull);
      expect(pending!.status, SPayRefundStatus.pending);
      expect(wallet.availableBalance, MockSpayWallet.initialAvailableBalance);
      expect(wallet.pendingRefundTotal, 195000);

      final succeeded = wallet.creditRefund(
        amount: 100000,
        source: SPayRefundSource.orderCancellation,
        referenceId: 'prd-ord-999',
        title: 'Pembatalan #PRD-2026-999',
      );
      expect(succeeded, isNotNull);
      expect(succeeded!.status, SPayRefundStatus.succeeded);
      expect(
        wallet.availableBalance,
        MockSpayWallet.initialAvailableBalance + 100000,
      );
      expect(wallet.movements.first.type, SPayMovementType.creditRefund);
      expect(wallet.movements.first.balanceAfter, wallet.availableBalance);
    });

    test('addBankAccount strips non-digits, validates input, and verifyBankAccount promotes status', () {
      expect(
        wallet.addBankAccount(
          bank: SupportedBank.bri,
          accountNumber: '123-45',
          accountHolderName: 'Budi Santoso',
        ),
        isNull,
      );
      expect(
        wallet.addBankAccount(
          bank: SupportedBank.bri,
          accountNumber: '1234567890',
          accountHolderName: '   ',
        ),
        isNull,
      );

      final added = wallet.addBankAccount(
        bank: SupportedBank.bri,
        accountNumber: '0022-0100-4455-88',
        accountHolderName: 'Budi Santoso',
      );
      expect(added, isNotNull);
      expect(added!.accountNumber, '00220100445588');
      expect(added.verificationStatus, BankVerificationStatus.pendingVerification);

      final verified = wallet.verifyBankAccount(added.id);
      expect(verified, isNotNull);
      expect(verified!.verificationStatus, BankVerificationStatus.verified);
      expect(wallet.verifiedBanks.any((b) => b.id == added.id), isTrue);
      expect(wallet.verifyBankAccount(added.id), isNull);
    });

    test('enforces 2-stage withdrawal validation (< 20.000, unverified bank, quote -> submit)', () {
      expect(wallet.quoteWithdrawal(19999), isNull);
      expect(wallet.quoteWithdrawal(wallet.availableBalance + 1), isNull);

      final quote = wallet.quoteWithdrawal(100000);
      expect(quote, isNotNull);
      expect(quote!.grossAmount, 100000);
      expect(quote.transferFee, SPayWalletController.biFastAdminFee);
      expect(quote.netAmount, 97500);

      // Unverified bank must be blocked
      expect(
        wallet.submitWithdrawal(amount: 50000, bankId: 'bnk-mandiri-2'),
        isNull,
      );
      expect(
        wallet.submitWithdrawal(amount: 15000, bankId: 'bnk-bca-1'),
        isNull,
      );

      final beforeAvailable = wallet.availableBalance;
      final beforeLocked = wallet.withdrawalLocked;
      final wd = wallet.submitWithdrawal(amount: 100000, bankId: 'bnk-bca-1');
      expect(wd, isNotNull);
      expect(wd!.status, WithdrawalStatus.requested);
      expect(wd.netAmount, 97500);
      expect(wallet.availableBalance, beforeAvailable - 100000);
      expect(wallet.withdrawalLocked, beforeLocked + 100000);
      expect(wallet.movements.first.type, SPayMovementType.debitWithdrawal);
      expect(wallet.movements.first.balanceAfter, wallet.availableBalance);
      // Existing wd-102 remains untouched
      expect(
        wallet.withdrawals.any(
          (w) => w.id == 'wd-102' && w.status == WithdrawalStatus.processing,
        ),
        isTrue,
      );

      wallet.resetForLogout();
      expect(wallet.availableBalance, MockSpayWallet.initialAvailableBalance);
      expect(wallet.withdrawalLocked, MockSpayWallet.initialWithdrawalLocked);
      expect(wallet.withdrawals.length, 2);
    });
  });

  group('ProductOrderController (05A Lifecycle & S-Pay Sync)', () {
    late SPayWalletController wallet;
    late ProductOrderController orders;
    late CartController cart;

    setUp(() {
      wallet = SPayWalletController();
      orders = ProductOrderController(spayWalletController: wallet);
      cart = CartController();
    });

    tearDown(() {
      cart.dispose();
      orders.dispose();
      wallet.dispose();
    });

    void seedMultiMerchantCart() {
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
      cart.addItem(
        productId: 'prd-oli-mesin',
        variantId: 'var-oli-4l',
        title: 'Oli Mesin 5W-30',
        variantName: '4L',
        merchantId: 'mrc-oto-nusantara',
        merchantName: 'OtoPart & Pelumas Resmi',
        unitPrice: 385000,
        stock: 5,
        quantity: 1,
        selected: false,
      );
    }

    test('createCheckoutFromCart creates multi-merchant group, preserves unselected cart items, and syncs orderSummaries', () {
      // Empty selection rejected
      expect(
        orders.createCheckoutFromCart(
          cartController: cart,
          recipientName: 'Budi Santoso',
          recipientPhone: '081234567890',
          addressStreet: 'Jl. Kemang Timur No. 18',
        ),
        isNull,
      );

      seedMultiMerchantCart();

      // Invalid recipient rejected
      expect(
        orders.createCheckoutFromCart(
          cartController: cart,
          recipientName: '',
          recipientPhone: '081234567890',
          addressStreet: 'Jl. Kemang Timur No. 18',
        ),
        isNull,
      );

      final checkout = orders.createCheckoutFromCart(
        cartController: cart,
        recipientName: 'Budi Santoso',
        recipientPhone: '081234567890',
        addressStreet: 'Jl. Kemang Timur No. 18',
        cityLabel: 'Jakarta Selatan, DKI Jakarta',
        paymentChannel: ProductPaymentChannel.vaBca,
        courierByMerchant: const {
          'mrc-sentra-hvac': DeliveryCourierOption.gosend,
          'mrc-elektro-part': DeliveryCourierOption.merchantDelivery,
        },
        merchantNotes: const {'mrc-sentra-hvac': 'Tolong bubble wrap'},
      );

      expect(checkout, isNotNull);
      expect(checkout!.paymentStatus, CheckoutPaymentStatus.pending);
      expect(checkout.orderIds.length, 2);
      expect(checkout.itemsSubtotal, 2 * 135000 + 78000);
      expect(checkout.customerServiceFee, 3000);
      expect(checkout.customerPaymentFee, 2500);
      expect(checkout.customerTax, 330);
      expect(
        checkout.totalAmount,
        checkout.itemsSubtotal +
            checkout.shippingFee +
            checkout.customerServiceFee +
            checkout.customerPaymentFee +
            checkout.customerTax,
      );
      expect(
        checkout.checkoutDeadline.difference(checkout.createdAt).inHours,
        6,
      );
      expect(
        checkout.channelDeadline.difference(checkout.createdAt).inMinutes,
        15,
      );

      // Unselected item remains in cart
      expect(cart.items.length, 1);
      expect(cart.items.single.productId, 'prd-oli-mesin');

      // Linked orders exist & match summaries
      final firstOrder = orders.findOrderById(checkout.orderIds.first)!;
      expect(firstOrder.canonicalStatus, CanonicalOrderStatus.paymentPending);
      expect(firstOrder.merchantNote, 'Tolong bubble wrap');
      expect(orders.findCheckoutById(firstOrder.id)?.id, checkout.id);
      expect(
        orders.orderSummaries.any(
          (s) =>
              s.id == firstOrder.id && s.status == ProductOrderStatus.belumBayar,
        ),
        isTrue,
      );
    });

    test('switchPaymentChannel, regenerateQr, and verifyCheckoutPayment move orders to confirmed', () {
      seedMultiMerchantCart();
      final checkout = orders.createCheckoutFromCart(
        cartController: cart,
        recipientName: 'Budi Santoso',
        recipientPhone: '081234567890',
        addressStreet: 'Jl. Kemang Timur No. 18',
        paymentChannel: ProductPaymentChannel.qris,
      )!;
      expect(checkout.customerPaymentFee, 0);

      final regen = orders.regenerateQr(checkout.id);
      expect(regen, isNotNull);
      expect(regen!.qrSeedVersion, 2);

      final switched = orders.switchPaymentChannel(
        checkout.id,
        ProductPaymentChannel.vaMandiri,
      );
      expect(switched, isNotNull);
      expect(switched!.paymentChannel, ProductPaymentChannel.vaMandiri);
      expect(switched.customerPaymentFee, 2500);
      expect(switched.totalAmount, checkout.totalAmount + 2500);

      final paid = orders.verifyCheckoutPayment(checkout.id);
      expect(paid, isNotNull);
      expect(paid!.paymentStatus, CheckoutPaymentStatus.paid);

      for (final orderId in paid.orderIds) {
        final ord = orders.findOrderById(orderId)!;
        expect(ord.canonicalStatus, CanonicalOrderStatus.confirmed);
        expect(ord.paymentStatus, CheckoutPaymentStatus.paid);
        expect(ord.paymentDeadline, isNull);
      }

      // Mutating channel or QR after paid must be blocked
      expect(
        orders.switchPaymentChannel(checkout.id, ProductPaymentChannel.qris),
        isNull,
      );
      expect(orders.regenerateQr(checkout.id), isNull);
    });

    test('cancelUnpaidCheckout cancels entire checkout group without crediting S-Pay', () {
      seedMultiMerchantCart();
      final checkout = orders.createCheckoutFromCart(
        cartController: cart,
        recipientName: 'Budi Santoso',
        recipientPhone: '081234567890',
        addressStreet: 'Jl. Kemang Timur No. 18',
      )!;
      final balanceBefore = wallet.availableBalance;

      expect(orders.cancelUnpaidCheckout(checkout.id, reason: '  '), isNull);
      final cancelled = orders.cancelUnpaidCheckout(
        checkout.id,
        reason: 'Ingin ubah alamat pengiriman',
      );
      expect(cancelled, isNotNull);
      expect(cancelled!.paymentStatus, CheckoutPaymentStatus.cancelled);
      for (final id in cancelled.orderIds) {
        final ord = orders.findOrderById(id)!;
        expect(ord.canonicalStatus, CanonicalOrderStatus.cancelled);
        expect(ord.paymentStatus, CheckoutPaymentStatus.cancelled);
      }
      expect(wallet.availableBalance, balanceBefore);
    });

    test('cancelConfirmedOrder credits 100% S-Pay wallet & updates movement ledger', () {
      seedMultiMerchantCart();
      final checkout = orders.createCheckoutFromCart(
        cartController: cart,
        recipientName: 'Budi Santoso',
        recipientPhone: '081234567890',
        addressStreet: 'Jl. Kemang Timur No. 18',
      )!;
      orders.verifyCheckoutPayment(checkout.id);
      final targetOrder = orders.findOrderById(checkout.orderIds.first)!;
      final beforeBalance = wallet.availableBalance;

      final cancelled = orders.cancelConfirmedOrder(
        targetOrder.id,
        reason: 'Salah pesan tipe freon',
      );
      expect(cancelled, isNotNull);
      expect(cancelled!.canonicalStatus, CanonicalOrderStatus.cancelled);
      expect(cancelled.refundStatus, 'SUCCEEDED');
      expect(cancelled.refundAmount, targetOrder.totalAmount);
      expect(wallet.availableBalance, beforeBalance + targetOrder.totalAmount);
      expect(wallet.refunds.first.source, SPayRefundSource.orderCancellation);
      expect(wallet.refunds.first.orderId, targetOrder.id);
      expect(wallet.movements.first.type, SPayMovementType.creditRefund);
      expect(wallet.movements.first.amount, targetOrder.totalAmount);
    });

    test('requestCancellationProcessing sets 12h SLA on processing and blocks cancel on packed+', () {
      // prd-ord-202 is processing
      final req = orders.requestCancellationProcessing(
        'prd-ord-202',
        reason: 'Ingin ganti ke 20A',
      );
      expect(req, isNotNull);
      expect(req!.canonicalStatus, CanonicalOrderStatus.processing);
      expect(req.cancellationRequestPending, isTrue);
      expect(req.cancellationSlaNote, contains('12 jam'));

      // Duplicate request blocked
      expect(
        orders.requestCancellationProcessing('prd-ord-202', reason: 'Lagi'),
        isNull,
      );

      // Advance to packed -> cancelConfirmed & requestCancellation blocked
      final packed = orders.advanceShipmentCheckpoint('shp-202');
      expect(packed!.canonicalStatus, CanonicalOrderStatus.packed);
      expect(
        orders.cancelConfirmedOrder('prd-ord-202', reason: 'Batal'),
        isNull,
      );
      expect(
        orders.requestCancellationProcessing('prd-ord-202', reason: 'Batal'),
        isNull,
      );
    });

    test('advanceShipmentCheckpoint progresses confirmed -> delivered with POD and confirmDelivered completes', () {
      // prd-ord-203 is delivering
      final arrived = orders.advanceShipmentCheckpoint('shp-203');
      expect(arrived, isNotNull);
      expect(arrived!.canonicalStatus, CanonicalOrderStatus.delivered);
      expect(arrived.pod, isNotNull);
      expect(arrived.pod!.photos.length, 4);

      final completed = orders.confirmDelivered('prd-ord-203');
      expect(completed, isNotNull);
      expect(completed!.canonicalStatus, CanonicalOrderStatus.completed);
      expect(
        orders.confirmDelivered('prd-ord-203'),
        isNull,
      );
    });

    test('submitProductReturn validates description/photos, credits S-Pay for REFUND, and submitWarrantyClaim / submitOrderReview update orderSummaries', () {
      // prd-ord-204 is delivered
      expect(
        orders.submitProductReturn(
          'prd-ord-204',
          itemProductIds: const ['prd-oli-mesin'],
          returnQuantity: 1,
          chosenSolution: 'REFUND',
          reason: 'Segel rusak',
          description: 'Pendek',
        ),
        isNull,
      );
      expect(
        orders.submitProductReturn(
          'prd-ord-204',
          itemProductIds: const ['prd-oli-mesin'],
          returnQuantity: 1,
          chosenSolution: 'REFUND',
          reason: 'Segel rusak',
          description: 'Tutup galon mengalami rembesan oli.',
          photoLabels: const ['1.jpg', '2.jpg', '3.jpg', '4.jpg'],
        ),
        isNull,
      );

      final pendingBefore = wallet.pendingRefundTotal;
      final returned = orders.submitProductReturn(
        'prd-ord-204',
        itemProductIds: const ['prd-oli-mesin'],
        returnQuantity: 1,
        chosenSolution: 'REFUND',
        reason: 'Segel kemasan rusak',
        description: 'Bagian tutup galon oli rembes saat paket dibuka.',
        photoLabels: const ['foto_1.jpg', 'foto_2.jpg'],
      );
      expect(returned, isNotNull);
      expect(returned!.returnRecord, isNotNull);
      expect(returned.returnRecord!.chosenSolution, 'REFUND');
      expect(wallet.pendingRefundTotal, greaterThan(pendingBefore));

      final claimed = orders.submitWarrantyClaim(
        'prd-ord-204',
        reason: 'Kemasan mengalami kebocoran segel pabrik.',
      );
      expect(claimed, isNotNull);
      expect(claimed!.warrantyClaimId, isNotNull);

      // prd-ord-207 is completed & unreviewed (penilaian)
      expect(
        orders.orderSummaries
            .firstWhere((s) => s.id == 'prd-ord-207')
            .status,
        ProductOrderStatus.penilaian,
      );
      expect(
        orders.submitOrderReview('prd-ord-207', rating: 6, comment: 'Mantap'),
        isNull,
      );
      final reviewed = orders.submitOrderReview(
        'prd-ord-207',
        rating: 5,
        comment: 'Pompa ban bekerja presisi dan pengiriman sangat cepat.',
      );
      expect(reviewed, isNotNull);
      expect(reviewed!.customerRating, 5);
      expect(
        orders.orderSummaries
            .firstWhere((s) => s.id == 'prd-ord-207')
            .status,
        ProductOrderStatus.selesai,
      );

      orders.resetForLogout();
      expect(orders.orders.length, 7);
      expect(orders.checkouts.length, 9);
    });
  });
}
