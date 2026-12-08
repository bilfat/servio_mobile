import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fixtures/mock_spay_wallet.dart';
import '../../fixtures/test_seeded_controllers.dart';

import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/after_sales/models/after_sales_constants.dart';
import '../../fixtures/mock_product_orders_05a_extra.dart';
import 'package:servio_mobile/features/after_sales/models/after_sales_models.dart';
import 'package:servio_mobile/features/after_sales/screens/complaint_mediation_screen.dart';
import 'package:servio_mobile/features/after_sales/screens/order_review_screen.dart';
import 'package:servio_mobile/features/after_sales/screens/return_eligibility_screen.dart';
import 'package:servio_mobile/features/product_orders/controllers/product_order_controller.dart';
import 'package:servio_mobile/features/product_orders/models/product_order_enums.dart';
import 'package:servio_mobile/features/product_orders/models/product_order_models.dart';
import 'package:servio_mobile/features/product_orders/widgets/product_order_after_sales_sheets.dart';
import 'package:servio_mobile/features/service_orders/models/product_order_summary_model.dart';
import 'package:servio_mobile/features/service_orders/widgets/order_review_warranty_sheets.dart';
import 'package:servio_mobile/features/spay/controllers/spay_wallet_controller.dart';
import 'package:servio_mobile/features/spay/models/spay_models.dart';
import 'package:servio_mobile/features/spay/screens/spay_wallet_screen.dart';
import 'package:servio_mobile/features/spay/widgets/refund_detail_sheet.dart';
import 'package:servio_mobile/features/spay/widgets/spay_movement_detail_sheet.dart';
import 'package:servio_mobile/features/spay/widgets/spay_withdraw_sheet.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';

Widget _buildHarness({
  required Widget home,
  List<String>? pushedRoutes,
  ThemeMode themeMode = ThemeMode.light,
  double textScale = 1.0,
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    darkTheme: AppTheme.dark(),
    themeMode: themeMode,
    onGenerateRoute: (settings) {
      if (settings.name != null) {
        pushedRoutes?.add(settings.name!);
      }
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => Scaffold(body: Text('Dest: ${settings.name}')),
      );
    },
    builder: (context, inner) {
      final media = MediaQuery.of(context);
      return MediaQuery(
        data: media.copyWith(textScaler: TextScaler.linear(textScale)),
        child: inner ?? const SizedBox.shrink(),
      );
    },
    home: home,
  );
}

Widget _buildSheetLauncher({
  required void Function(BuildContext) onLaunch,
  ThemeMode themeMode = ThemeMode.light,
  double textScale = 1.0,
}) {
  return _buildHarness(
    themeMode: themeMode,
    textScale: textScale,
    home: Builder(
      builder: (ctx) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => onLaunch(ctx),
            child: const Text('Buka Sheet'),
          ),
        ),
      ),
    ),
  );
}

ProductOrderModel _buildMultiItemCompletedOrder() {
  final now = DateTime.now();
  return ProductOrderModel(
    id: 'prd-ord-multi',
    orderNumber: '#PRD-2026-888',
    checkoutGroupId: 'chk-888',
    canonicalStatus: CanonicalOrderStatus.completed,
    paymentStatus: CheckoutPaymentStatus.paid,
    paymentChannel: ProductPaymentChannel.qris,
    createdAt: now.subtract(const Duration(days: 2)),
    orderedAtLabel: '2 hari lalu',
    merchantId: 'mrc-elektro-part',
    merchantName: 'ElektroPart Nusantara',
    courier: DeliveryCourierOption.gosend,
    trackingCode: 'GS-888',
    shipmentId: 'shp-888',
    distanceKm: 3.0,
    recipientName: MockProductOrders05aExtra.defaultRecipientName,
    recipientPhone: MockProductOrders05aExtra.defaultRecipientPhone,
    addressStreet: MockProductOrders05aExtra.defaultAddressStreet,
    cityLabel: MockProductOrders05aExtra.defaultCityLabel,
    items: const [
      ProductOrderLineSummary(
        productId: 'prd-mcb-schneider',
        title: 'MCB Schneider 16A',
        variantName: 'Putih',
        quantity: 1,
        unitPrice: 78000,
      ),
      ProductOrderLineSummary(
        productId: 'prd-mcb-schneider',
        title: 'MCB Schneider 16A (Duplicate SKU)',
        variantName: 'Putih',
        quantity: 1,
        unitPrice: 78000,
      ),
      ProductOrderLineSummary(
        productId: 'prd-filter-ac',
        title: 'Filter AC HEPA',
        variantName: 'Standar',
        quantity: 2,
        unitPrice: 75000,
      ),
    ],
    itemsSubtotal: 306000,
    shippingFee: 15000,
    customerServiceFee: 0,
    customerPaymentFee: 0,
    customerTax: 0,
    totalAmount: 321000,
  );
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(FloatingToast.dismiss);

  group('1. ReturnEligibilityScreen (/returns/new) parity', () {
    testWidgets(
      'supports orderItemId, default hasUnboxingVideo=true, Policy Source, 4-card quota grid, and Step 12 handoff',
      (tester) async {
        final controller = createSeededAfterSalesController();
        final pushedRoutes = <String>[];
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _buildHarness(
            pushedRoutes: pushedRoutes,
            home: ReturnEligibilityScreen(controller: controller),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('return_order_item_id_field')),
          findsOneWidget,
        );
        final checkbox = tester.widget<CheckboxListTile>(
          find.byType(CheckboxListTile),
        );
        expect(checkbox.value, isTrue);

        await tester.tap(find.text('item-02'));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Periksa Kelayakan Retur'),
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Periksa Kelayakan Retur'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Periksa Kelayakan Retur'));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Kebijakan Retur Standar Servio'),
          findsOneWidget,
        );
        expect(find.text('Jendela Retur'), findsOneWidget);
        expect(find.text('Kuantitas Diajukan'), findsOneWidget);
        expect(find.text('Sisa Dapat Diretur'), findsOneWidget);
        expect(find.text('Syarat Bukti Fisik'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.textContaining('Pilih Solusi yang Diharapkan (Handoff Tahap 12)'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.textContaining('Pilih Solusi yang Diharapkan (Handoff Tahap 12)'),
          findsOneWidget,
        );

        await tester.scrollUntilVisible(
          find.text('Tukar Barang Baru'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Tukar Barang Baru'));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Ajukan & Lanjutkan ke Retur'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Ajukan & Lanjutkan ke Retur'));
        await tester.pumpAndSettle();

        expect(
          pushedRoutes.any((r) => r.startsWith('/returns/ret-elig-')),
          isTrue,
        );
      },
    );
  });

  group('2. ComplaintMediationScreen (/complaints/:id) parity', () {
    testWidgets(
      'displays reason/parties cards, attaches photo evidence in reply, and escalates appeal to Supervisor (2x24 jam)',
      (tester) async {
        final spay = createSeededSPayWalletController();
        final controller = createSeededAfterSalesController(spayWalletController: spay);
        addTearDown(() {
          controller.dispose();
          spay.dispose();
        });
        final initialSpay = spay.availableBalance;

        await tester.pumpWidget(
          _buildHarness(
            home: ComplaintMediationScreen(
              caseId: 'disp-901',
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kendala yang Dilaporkan'), findsOneWidget);
        expect(find.text('Pihak Terkait'), findsOneWidget);
        expect(find.text('Sejuk Jaya Teknik'), findsOneWidget);
        expect(find.text('Rina Pelanggan'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Tambah Foto Bukti'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Tambah Foto Bukti'));
        await tester.pumpAndSettle();
        expect(find.text('bukti_mediasi_1.jpg'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('dispute_reply_field')),
          'Terlampir foto unit outdoor.',
        );
        await tester.tap(find.text('Kirim Balasan'));
        await tester.pumpAndSettle();
        expect(find.text('Terlampir foto unit outdoor.'), findsOneWidget);
        expect(
          controller.findDisputeById('disp-901')?.messages.last.photoLabels,
          contains('bukti_mediasi_1.jpg'),
        );

        await tester.scrollUntilVisible(
          find.text('Ajukan Banding (Minta Refund Penuh)'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Ajukan Banding (Minta Refund Penuh)'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('appeal_reason_field')),
          'Sudah dua kali gagal perbaikan.',
        );
        await tester.ensureVisible(find.text('Konfirmasi Banding'));
        await tester.tap(find.text('Konfirmasi Banding'));
        await tester.pumpAndSettle();

        final updated = controller.findDisputeById('disp-901')!;
        expect(updated.status, DisputeCaseStatus.underAppeal);
        expect(updated.appealSlaNote, 'Supervisor Resolusi Servio (2x24 jam)');
        expect(spay.availableBalance, initialSpay);
        await tester.scrollUntilVisible(
          find.text('Banding Dalam Peninjauan'),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Banding Dalam Peninjauan'), findsOneWidget);
      },
    );
  });

  group('3. Reviews (/reviews/:id, 05A OrderReviewModal, 05B OrderReviewSheet)', () {
    testWidgets(
      'OrderReviewScreen renders 7 preset tags and orderedAt/submittedAt timestamps',
      (tester) async {
        final controller = createSeededAfterSalesController();
        addTearDown(controller.dispose);
        expect(AfterSalesConstants.reviewPresetTags.length, 7);

        await tester.pumpWidget(
          _buildHarness(
            home: OrderReviewScreen(orderId: 'ord-109', controller: controller),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Tanggal Order: 18 Nov 2026'), findsOneWidget);
        for (final tag in AfterSalesConstants.reviewPresetTags) {
          expect(find.text(tag), findsOneWidget);
        }

        await tester.scrollUntilVisible(
          find.text('Kirim Ulasan Permanen'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Kirim Ulasan Permanen'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Kirim Ulasan Permanen'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.textContaining('Tanggal Ulasan: Hari ini'),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.textContaining('Tanggal Ulasan: Hari ini'), findsOneWidget);
      },
    );

    testWidgets(
      '05A OrderReviewModal deduplicates multi-item ratings, submits merchant rating, and displays read-only Business Reply',
      (tester) async {
        final multiOrder = _buildMultiItemCompletedOrder();
        final controller = ProductOrderController(
          initialOrders: [multiOrder],
          initialCheckouts: const [],
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _buildSheetLauncher(
            onLaunch: (ctx) => showOrderReviewModal(
              ctx,
              controller: controller,
              order: multiOrder,
            ),
          ),
        );
        await tester.tap(find.text('Buka Sheet'));
        await tester.pumpAndSettle();

        expect(find.text('1. Nilai Kualitas Produk (2 Item)'), findsOneWidget);
        expect(find.text('MCB Schneider 16A'), findsOneWidget);
        expect(find.text('Filter AC HEPA'), findsOneWidget);
        expect(find.textContaining('Duplicate SKU'), findsNothing);

        await tester.tap(find.byTooltip('Bintang 4'));
        await tester.ensureVisible(find.byTooltip('Bintang Item 2 5'));
        await tester.tap(find.byTooltip('Bintang Item 2 5'));
        await tester.ensureVisible(find.byTooltip('Bintang Toko 4'));
        await tester.tap(find.byTooltip('Bintang Toko 4'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Kirim Ulasan'));
        await tester.tap(find.text('Kirim Ulasan'));
        await tester.pumpAndSettle();

        final saved = controller.findOrderById('prd-ord-multi')!;
        expect(saved.isReviewed, isTrue);
        expect(saved.customerMerchantRating, 4);
        expect(saved.customerItemRatings['prd-mcb-schneider'], 4);
        expect(saved.customerItemRatings['prd-filter-ac'], 5);

        // Re-open reviewed order -> permanent read-only view
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Buka Sheet'));
        await tester.pumpAndSettle();
        expect(find.text('Ulasan Permanen Terverifikasi'), findsOneWidget);
        expect(find.text('Kirim Ulasan'), findsNothing);
      },
    );

    testWidgets(
      '05B OrderReviewSheet shows Service + Provider + Technician ratings and read-only Business Reply for ord-101',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _buildSheetLauncher(
            onLaunch: (ctx) => showOrderReviewSheet(
              ctx,
              controller: controller,
              orderId: 'ord-102',
            ),
          ),
        );
        await tester.tap(find.text('Buka Sheet'));
        await tester.pumpAndSettle();

        expect(find.textContaining('2. Reputasi Penyedia Jasa'), findsOneWidget);
        expect(find.textContaining('3. Kinerja Teknisi'), findsOneWidget);
        await tester.ensureVisible(find.byTooltip('Bintang Penyedia 4'));
        await tester.tap(find.byTooltip('Bintang Penyedia 4'));
        await tester.ensureVisible(find.byTooltip('Bintang Teknisi 5'));
        await tester.tap(find.byTooltip('Bintang Teknisi 5'));
        await tester.ensureVisible(find.text('Kirim Ulasan'));
        await tester.tap(find.text('Kirim Ulasan'));
        await tester.pumpAndSettle();

        final updated = controller.findOrderById('ord-102')!;
        expect(updated.customerProviderRating, 4);
        expect(updated.customerWorkerRating, 5);

        // Read-only Business Reply on ord-101
        await tester.pumpWidget(
          _buildSheetLauncher(
            onLaunch: (ctx) => showOrderReviewSheet(
              ctx,
              controller: controller,
              orderId: 'ord-101',
            ),
          ),
        );
        await tester.tap(find.text('Buka Sheet'));
        await tester.pumpAndSettle();
        expect(find.text('Ulasan Permanen Terverifikasi'), findsOneWidget);
        expect(
          find.textContaining('Balasan Resmi OtoCare Express Garage'),
          findsOneWidget,
        );
      },
    );
  });

  group('4. SPayWalletScreen (/spay) & Withdraw parity', () {
    testWidgets(
      'shows Refresh, tab counts (N), RefundDetailSheet 4 CTAs & Finance-06 timestamps, Tab 2 direction filter/search/detail modal, and isReversed strikethrough',
      (tester) async {
        final controller = createSeededSPayWalletController();
        addTearDown(controller.dispose);
        controller.creditRefund(
          amount: 45000,
          source: SPayRefundSource.afterSales07,
          referenceId: 'wrm-rev-1',
          title: 'Reversal Uji',
          status: SPayRefundStatus.reversed,
        );

        await tester.pumpWidget(
          _buildHarness(home: SPayWalletScreen(controller: controller)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Refresh'), findsOneWidget);
        expect(find.text('Riwayat Refund (5)'), findsOneWidget);
        expect(find.text('Riwayat Mutasi (3)'), findsOneWidget);
        expect(find.text('Rekening Bank (2)'), findsOneWidget);
        expect(find.text('Pencairan (2)'), findsOneWidget);

        // Reversed strikethrough in list
        final reversedText = tester.widget<Text>(find.text('+Rp 45.000').first);
        expect(reversedText.style?.decoration, TextDecoration.lineThrough);

        // Open RefundDetailSheet for ref-101 (has caseId, breakdown, 3 Finance-06 timestamps, 4 CTAs)
        final refFinder = find.text('Klaim Garansi & Retur #WRM-2026-01');
        await tester.ensureVisible(refFinder);
        await tester.tap(refFinder);
        await tester.pumpAndSettle();

        expect(find.byType(RefundDetailSheet), findsOneWidget);
        expect(find.text('Kasus #case-wrm-01'), findsWidgets);
        expect(find.text('Linimasa Proses Finance 06'), findsOneWidget);
        expect(find.text('1. Pengajuan'), findsOneWidget);
        expect(find.text('2. Pendanaan'), findsOneWidget);
        expect(find.text('3. Dikreditkan'), findsOneWidget);
        expect(find.text('Lihat Klaim'), findsOneWidget);
        expect(find.text('Lihat Order Asal'), findsOneWidget);
        expect(find.text('Lihat Mutasi'), findsOneWidget);
        expect(find.text('Tarik Dana'), findsOneWidget);

        // Tap Lihat Mutasi -> switches directly to Tab 2
        await tester.ensureVisible(find.text('Lihat Mutasi'));
        await tester.tap(find.text('Lihat Mutasi'));
        await tester.pumpAndSettle();

        expect(find.text('Dana Masuk'), findsOneWidget);
        expect(find.text('Dana Keluar'), findsOneWidget);

        // Filter Dana Keluar
        await tester.tap(find.text('Dana Keluar'));
        await tester.pumpAndSettle();
        expect(find.text('-Rp 50.000'), findsOneWidget);
        expect(find.text('+Rp 130.000'), findsNothing);

        // Search
        await tester.tap(find.text('Semua'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('spay_movement_search_field')),
          'RFN-2026-0102',
        );
        await tester.pumpAndSettle();
        expect(find.text('+Rp 130.000'), findsOneWidget);
        expect(find.text('-Rp 50.000'), findsNothing);

        // Tap movement row -> Bukti Mutasi S-Pay Detail Modal
        await tester.tap(find.text('RFN-2026-0102 · 6 hari lalu, 11:45 WIB'));
        await tester.pumpAndSettle();
        expect(find.byType(SPayMovementDetailSheet), findsOneWidget);
        expect(find.text('Bukti Mutasi S-Pay'), findsOneWidget);
      },
    );

    testWidgets(
      'SPayWithdrawSheet handles empty verifiedBanks with inline Add Bank + auto-verify, and Simulasi Gagal mode',
      (tester) async {
        final controller = SPayWalletController(
          initialAvailableBalance: MockSpayWallet.initialAvailableBalance,
          initialWithdrawalLocked: MockSpayWallet.initialWithdrawalLocked,
          initialRefunds: MockSpayWallet.createInitialRefunds(),
          initialMovements: MockSpayWallet.createInitialMovements(),
          initialBanks: const [],
          initialWithdrawals: MockSpayWallet.createInitialWithdrawals(),
        );
        addTearDown(controller.dispose);
        final beforeBalance = controller.availableBalance;

        await tester.pumpWidget(
          _buildHarness(home: SPayWalletScreen(controller: controller)),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Tarik ke Rekening Bank'));
        await tester.tap(find.text('Tarik ke Rekening Bank'));
        await tester.pumpAndSettle();
        expect(find.byType(SPayWithdrawSheet), findsOneWidget);
        expect(find.text('Belum Ada Rekening Terverifikasi'), findsOneWidget);

        await tester.tap(find.text('+ Tambah Rekening Baru').last);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('spay_bank_account_number_field')),
          '8830129841',
        );
        await tester.enterText(
          find.byKey(const Key('spay_bank_holder_field')),
          'Rina Pelanggan',
        );
        await tester.tap(find.text('Simpan Rekening'));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        expect(controller.verifiedBanks.length, 1);
        expect(find.text('BCA •••• 9841'), findsOneWidget);

        await tester.tap(find.text('50rb'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Hitung Estimasi Biaya Transfer'));
        await tester.tap(find.text('Hitung Estimasi Biaya Transfer'));
        await tester.pumpAndSettle();
        expect(find.text('Gratis (Rp 0)'), findsOneWidget);

        // Select Simulasi Gagal
        await tester.ensureVisible(find.text('Simulasi Gagal'));
        await tester.tap(find.text('Simulasi Gagal'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Lanjut Konfirmasi'));
        await tester.tap(find.text('Lanjut Konfirmasi'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Ajukan Pencairan'));
        await tester.tap(find.text('Ajukan Pencairan'));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        expect(find.text('Simulasi Pencairan Gagal'), findsOneWidget);
        expect(controller.availableBalance, beforeBalance);
        expect(controller.withdrawals.first.status, WithdrawalStatus.failed);
      },
    );
  });

  group('5. 360px + 1.3x TextScaler Dark Mode overflow safety', () {
    testWidgets('all updated screens and sheets render without overflow', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final afterSales = createSeededAfterSalesController();
      final spay = createSeededSPayWalletController();
      final prodCtrl = createSeededProductOrderController();
      final srvCtrl = createSeededServiceOrderController();
      addTearDown(() {
        afterSales.dispose();
        spay.dispose();
        prodCtrl.dispose();
        srvCtrl.dispose();
      });

      for (final screen in [
        ReturnEligibilityScreen(controller: afterSales),
        ComplaintMediationScreen(caseId: 'disp-901', controller: afterSales),
        OrderReviewScreen(orderId: 'ord-109', controller: afterSales),
        SPayWalletScreen(controller: spay),
      ]) {
        await tester.pumpWidget(
          _buildHarness(
            themeMode: ThemeMode.dark,
            textScale: 1.3,
            home: screen,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      // Also check OrderReviewModal & OrderReviewSheet at 360px + 1.3x Dark
      await tester.pumpWidget(
        _buildSheetLauncher(
          themeMode: ThemeMode.dark,
          textScale: 1.3,
          onLaunch: (ctx) => showOrderReviewModal(
            ctx,
            controller: prodCtrl,
            order: prodCtrl.findOrderById('prd-ord-205')!,
          ),
        ),
      );
      await tester.tap(find.text('Buka Sheet'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Tutup'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        _buildSheetLauncher(
          themeMode: ThemeMode.dark,
          textScale: 1.3,
          onLaunch: (ctx) => showOrderReviewSheet(
            ctx,
            controller: srvCtrl,
            orderId: 'ord-101',
          ),
        ),
      );
      await tester.tap(find.text('Buka Sheet'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
