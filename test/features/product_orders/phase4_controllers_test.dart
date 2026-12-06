import 'package:flutter_test/flutter_test.dart';
import 'package:servio_mobile/core/state/cart_controller.dart';
import 'package:servio_mobile/data/mock/mock_spay_wallet.dart';
import 'package:servio_mobile/features/product_orders/controllers/product_order_controller.dart';
import 'package:servio_mobile/features/product_orders/models/product_order_enums.dart';
import 'package:servio_mobile/features/product_orders/models/product_order_models.dart';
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
      expect(quote.transferFee, 0);
      expect(quote.netAmount, 100000);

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
      expect(wd.netAmount, 100000);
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

    test('quoteWithdrawal returns null when verifiedBanks is empty or bankId is unverified', () {
      expect(wallet.quoteWithdrawal(50000, bankId: 'bnk-mandiri-2'), isNull);
      expect(wallet.quoteWithdrawal(50000, bankId: 'bnk-unknown'), isNull);
      expect(
        wallet.quoteWithdrawal(50000, bankId: 'bnk-bca-1')?.bankDestinationId,
        'bnk-bca-1',
      );

      final emptyWallet = SPayWalletController(initialBanks: const []);
      addTearDown(emptyWallet.dispose);
      expect(emptyWallet.verifiedBanks, isEmpty);
      expect(emptyWallet.quoteWithdrawal(50000), isNull);
      expect(
        emptyWallet.quoteWithdrawal(50000, bankId: 'bnk-bca-1'),
        isNull,
      );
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
      expect(
        checkout.customerPaymentFee,
        ProductPaymentChannel.vaBca.gatewayFee,
      );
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
      expect(
        checkout.customerPaymentFee,
        ProductPaymentChannel.qris.gatewayFee,
      );

      final regen = orders.regenerateQr(checkout.id);
      expect(regen, isNotNull);
      expect(regen!.qrSeedVersion, 2);

      final switched = orders.switchPaymentChannel(
        checkout.id,
        ProductPaymentChannel.vaMandiri,
      );
      expect(switched, isNotNull);
      expect(switched!.paymentChannel, ProductPaymentChannel.vaMandiri);
      expect(
        switched.customerPaymentFee,
        ProductPaymentChannel.vaMandiri.gatewayFee,
      );
      expect(
        switched.totalAmount,
        checkout.totalAmount +
            ProductPaymentChannel.vaMandiri.gatewayFee -
            ProductPaymentChannel.qris.gatewayFee,
      );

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
      // Duplicate review blocked
      expect(
        orders.submitOrderReview(
          'prd-ord-207',
          rating: 4,
          comment: 'Ulasan kedua seharusnya ditolak.',
        ),
        isNull,
      );
      expect(orders.findOrderById('prd-ord-207')!.customerRating, 5);

      orders.resetForLogout();
      expect(orders.orders.length, 7);
      expect(orders.checkouts.length, 9);
    });

    test('switchPaymentChannel(qris <-> vaBca) keeps checkout/order total invariant and cancelConfirmedOrder refunds updated total', () {
      seedMultiMerchantCart();
      final multi = orders.createCheckoutFromCart(
        cartController: cart,
        recipientName: 'Budi Santoso',
        recipientPhone: '081234567890',
        addressStreet: 'Jl. Kemang Timur No. 18',
        paymentChannel: ProductPaymentChannel.qris,
      )!;

      int sumLinkedTotals(String checkoutId) => orders.orders
          .where((o) => o.checkoutGroupId == checkoutId)
          .fold<int>(0, (sum, o) => sum + o.totalAmount);

      expect(sumLinkedTotals(multi.id), multi.totalAmount);

      final switchedToVa = orders.switchPaymentChannel(
        multi.id,
        ProductPaymentChannel.vaBca,
      )!;
      expect(sumLinkedTotals(multi.id), switchedToVa.totalAmount);
      expect(
        orders.findOrderById(switchedToVa.orderIds.first)!.customerPaymentFee,
        ProductPaymentChannel.vaBca.gatewayFee,
      );

      final switchedBackToQris = orders.switchPaymentChannel(
        multi.id,
        ProductPaymentChannel.qris,
      )!;
      expect(sumLinkedTotals(multi.id), switchedBackToQris.totalAmount);
      expect(
        orders.findOrderById(switchedBackToQris.orderIds.first)!.customerPaymentFee,
        ProductPaymentChannel.qris.gatewayFee,
      );

      // Single-merchant checkout: qris -> vaBca -> verify -> cancelConfirmedOrder refunds updated total
      cart.addItem(
        productId: 'prd-freon-r32',
        variantId: 'var-r32-800g',
        title: 'Freon R32',
        variantName: '800g',
        merchantId: 'mrc-sentra-hvac',
        merchantName: 'Sentra Sparepart HVAC',
        unitPrice: 135000,
        stock: 10,
        quantity: 1,
      );
      final single = orders.createCheckoutFromCart(
        cartController: cart,
        recipientName: 'Budi Santoso',
        recipientPhone: '081234567890',
        addressStreet: 'Jl. Kemang Timur No. 18',
        paymentChannel: ProductPaymentChannel.qris,
      )!;
      final singleVa = orders.switchPaymentChannel(
        single.id,
        ProductPaymentChannel.vaBca,
      )!;
      expect(
        orders.findOrderById(singleVa.orderIds.single)!.totalAmount,
        singleVa.totalAmount,
      );

      orders.verifyCheckoutPayment(singleVa.id);
      final beforeBalance = wallet.availableBalance;
      final cancelled = orders.cancelConfirmedOrder(
        singleVa.orderIds.single,
        reason: 'Batal setelah ganti VA',
      )!;
      expect(cancelled.refundAmount, singleVa.totalAmount);
      expect(wallet.availableBalance, beforeBalance + singleVa.totalAmount);
    });

    test('submitProductReturn rejects unknown itemProductIds and excess returnQuantity', () {
      // Unknown product ID on prd-ord-204
      expect(
        orders.submitProductReturn(
          'prd-ord-204',
          itemProductIds: const ['prd-unknown'],
          returnQuantity: 1,
          chosenSolution: 'REFUND',
          reason: 'Barang salah',
          description: 'Produk tidak dikenal seharusnya ditolak sistem.',
        ),
        isNull,
      );
      expect(
        orders.submitProductReturn(
          'prd-ord-204',
          itemProductIds: const ['prd-oli-mesin', 'prd-unknown'],
          returnQuantity: 1,
          chosenSolution: 'REFUND',
          reason: 'Barang salah',
          description: 'Kombinasi ID produk tidak dikenal harus ditolak.',
        ),
        isNull,
      );
      // Quantity exceeding selected item purchased quantity (1)
      expect(
        orders.submitProductReturn(
          'prd-ord-204',
          itemProductIds: const ['prd-oli-mesin'],
          returnQuantity: 2,
          chosenSolution: 'REFUND',
          reason: 'Segel rusak',
          description: 'Jumlah retur melebihi jumlah beli item terpilih.',
        ),
        isNull,
      );

      // Multi-item single-merchant order: Item A qty 2 @135k, Item B qty 1 @78k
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
        productId: 'prd-kapasitor-ac',
        variantId: 'var-kap-25uf',
        title: 'Kapasitor AC 25uF',
        variantName: '25uF',
        merchantId: 'mrc-sentra-hvac',
        merchantName: 'Sentra Sparepart HVAC',
        unitPrice: 78000,
        stock: 10,
        quantity: 1,
      );
      final chk = orders.createCheckoutFromCart(
        cartController: cart,
        recipientName: 'Budi Santoso',
        recipientPhone: '081234567890',
        addressStreet: 'Jl. Kemang Timur No. 18',
      )!;
      orders.verifyCheckoutPayment(chk.id);
      final ordId = chk.orderIds.single;
      final shpId = orders.findOrderById(ordId)!.shipmentId;
      for (var i = 0; i < 4; i++) {
        orders.advanceShipmentCheckpoint(shpId);
      }

      // Choosing only Kapasitor (qty 1) with returnQuantity 2 must fail even though order.totalQuantity == 3
      expect(
        orders.submitProductReturn(
          ordId,
          itemProductIds: const ['prd-kapasitor-ac'],
          returnQuantity: 2,
          chosenSolution: 'REFUND',
          reason: 'Unit mati',
          description: 'Jumlah melebihi kuantitas item terpilih.',
        ),
        isNull,
      );

      final validReturn = orders.submitProductReturn(
        ordId,
        itemProductIds: const ['prd-kapasitor-ac'],
        returnQuantity: 1,
        chosenSolution: 'REFUND',
        reason: 'Unit kapasitor lemah',
        description: 'Kapasitor tidak mengangkat kompresor saat dipasang.',
      );
      expect(validReturn, isNotNull);
      expect(validReturn!.refundAmount, 78000);
    });

    test('verifyCheckoutPayment returns null when linked orders are missing or already confirmed/cancelled', () {
      final now = DateTime.now();
      final pendingCheckout = CheckoutGroupModel(
        id: 'chk-guard-1',
        checkoutNumber: 'CHK-2026-991',
        paymentStatus: CheckoutPaymentStatus.pending,
        paymentChannel: ProductPaymentChannel.qris,
        createdAt: now,
        checkoutDeadline: now.add(const Duration(hours: 6)),
        channelDeadline: now.add(const Duration(minutes: 15)),
        orderIds: const ['ord-guard-1'],
        itemsSubtotal: 100000,
        shippingFee: 10000,
        customerServiceFee: 3000,
        customerPaymentFee: ProductPaymentChannel.qris.gatewayFee,
        customerTax: 330,
        totalAmount: 114830,
        recipientName: 'Budi Santoso',
        recipientPhone: '081234567890',
        addressStreet: 'Jl. Kemang Timur No. 18',
        cityLabel: 'Jakarta Selatan',
      );

      // 1. Missing linked orders
      final missingOrdersController = ProductOrderController(
        initialOrders: const [],
        initialCheckouts: [pendingCheckout],
      );
      addTearDown(missingOrdersController.dispose);
      expect(
        missingOrdersController.verifyCheckoutPayment(pendingCheckout.id),
        isNull,
      );

      ProductOrderModel buildOrder(CanonicalOrderStatus status) =>
          ProductOrderModel(
            id: 'ord-guard-1',
            orderNumber: '#PRD-2026-991',
            checkoutGroupId: pendingCheckout.id,
            canonicalStatus: status,
            paymentStatus: CheckoutPaymentStatus.pending,
            paymentChannel: ProductPaymentChannel.qris,
            createdAt: now,
            merchantId: 'mrc-sentra-hvac',
            merchantName: 'Sentra Sparepart HVAC',
            courier: DeliveryCourierOption.merchantDelivery,
            trackingCode: 'TRK-991',
            shipmentId: 'shp-991',
            distanceKm: 2.0,
            recipientName: 'Budi Santoso',
            recipientPhone: '081234567890',
            addressStreet: 'Jl. Kemang Timur No. 18',
            cityLabel: 'Jakarta Selatan',
            items: const [
              ProductOrderLineSummary(
                productId: 'prd-a',
                title: 'Produk A',
                variantName: 'Std',
                quantity: 1,
                unitPrice: 100000,
              ),
            ],
            itemsSubtotal: 100000,
            shippingFee: 10000,
            customerServiceFee: 3000,
            customerPaymentFee: ProductPaymentChannel.qris.gatewayFee,
            customerTax: 330,
            totalAmount: 114830,
          );

      // 2. Linked order already confirmed
      final confirmedController = ProductOrderController(
        initialOrders: [buildOrder(CanonicalOrderStatus.confirmed)],
        initialCheckouts: [pendingCheckout],
      );
      addTearDown(confirmedController.dispose);
      expect(
        confirmedController.verifyCheckoutPayment(pendingCheckout.id),
        isNull,
      );

      // 3. Linked order already cancelled
      final cancelledController = ProductOrderController(
        initialOrders: [buildOrder(CanonicalOrderStatus.cancelled)],
        initialCheckouts: [pendingCheckout],
      );
      addTearDown(cancelledController.dispose);
      expect(
        cancelledController.verifyCheckoutPayment(pendingCheckout.id),
        isNull,
      );
    });
  });
}
