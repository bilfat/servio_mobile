import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fixtures/test_seeded_controllers.dart';

import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import '../../fixtures/mock_product_orders_05a.dart';
import '../../fixtures/mock_product_orders_05a_extra.dart';
import 'package:servio_mobile/features/product_orders/controllers/product_order_controller.dart';
import 'package:servio_mobile/features/product_orders/models/product_order_enums.dart';
import 'package:servio_mobile/features/product_orders/models/product_order_models.dart';
import 'package:servio_mobile/features/product_orders/screens/product_order_detail_screen.dart';
import 'package:servio_mobile/features/product_orders/screens/shipment_tracking_screen.dart';
import 'package:servio_mobile/features/product_orders/widgets/pod_gallery_card.dart';
import 'package:servio_mobile/features/product_orders/widgets/product_order_action_sheets.dart';
import 'package:servio_mobile/features/product_orders/widgets/product_order_actions_section.dart';
import 'package:servio_mobile/features/product_orders/widgets/product_order_sticky_bar.dart';
import 'package:servio_mobile/features/product_orders/widgets/shipment_manifest_timeline.dart';
import 'package:servio_mobile/features/service_orders/models/product_order_summary_model.dart';
import 'package:servio_mobile/shared/widgets/countdown_timer_pill.dart';
import 'package:servio_mobile/shared/widgets/empty_state_view.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';

void main() {
  final copiedValues = <String>[];

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    copiedValues.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            final args = call.arguments as Map<dynamic, dynamic>?;
            final text = args?['text']?.toString();
            if (text != null) copiedValues.add(text);
            return null;
          }
          return null;
        });
  });

  tearDown(() {
    FloatingToast.dismiss();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  Widget buildHarness(
    WidgetTester tester, {
    required Widget home,
    List<String>? pushedRoutes,
    ThemeData? theme,
    double width = 390,
    double height = 844,
    double textScale = 1.0,
  }) {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    return MediaQuery(
      data: MediaQueryData(
        size: Size(width, height),
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        theme: theme ?? AppTheme.light(),
        onGenerateRoute: (settings) {
          if (settings.name != null) {
            pushedRoutes?.add(settings.name!);
          }
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => Scaffold(
              appBar: AppBar(title: const Text('Dest')),
              body: Text('Dest: ${settings.name}'),
            ),
          );
        },
        home: home,
      ),
    );
  }

  Future<void> scrollToAndTap(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
  }

  Future<void> tapInSheet(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      150,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(finder);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(finder);
  }

  ProductOrderModel buildDeliveredMultiQtyOrder() {
    final now = DateTime.now();
    return ProductOrderModel(
      id: 'prd-ord-ret-1',
      orderNumber: '#PRD-2026-999',
      checkoutGroupId: 'chk-999',
      canonicalStatus: CanonicalOrderStatus.delivered,
      paymentStatus: CheckoutPaymentStatus.paid,
      paymentChannel: ProductPaymentChannel.qris,
      createdAt: now.subtract(const Duration(days: 1)),
      deliveredAt: now.subtract(const Duration(hours: 2)),
      orderedAtLabel: 'Kemarin, 14:00 WIB',
      merchantId: 'mrc-elektro-part',
      merchantName: 'ElektroPart Nusantara',
      courier: DeliveryCourierOption.gosend,
      courierDriverName: 'Bambang Suryadi',
      courierDriverPhone: '0813-4455-8899',
      trackingCode: 'GS-JKT-99901',
      shipmentId: 'shp-999',
      distanceKm: 4.5,
      recipientName: MockProductOrders05aExtra.defaultRecipientName,
      recipientPhone: MockProductOrders05aExtra.defaultRecipientPhone,
      addressStreet: MockProductOrders05aExtra.defaultAddressStreet,
      cityLabel: MockProductOrders05aExtra.defaultCityLabel,
      items: const [
        ProductOrderLineSummary(
          productId: 'prd-mcb-schneider',
          title: 'MCB Proteksi Listrik 1 Phase Domae SNI',
          variantName: '16A (3.500W)',
          quantity: 2,
          unitPrice: 78000,
        ),
        ProductOrderLineSummary(
          productId: 'prd-filter-ac',
          title: 'Filter AC Anti-Bakteri HEPA',
          variantName: 'Ukuran Standar',
          quantity: 1,
          unitPrice: 75000,
        ),
      ],
      itemsSubtotal: 231000,
      shippingFee: 15000,
      customerServiceFee: 2500,
      customerPaymentFee: 1500,
      customerTax: 2000,
      totalAmount: 252000,
      pod: MockProductOrders05aExtra.buildDeliveredPod(
        prefix: 'ord999',
        deliveredAtLabel: 'Hari ini, 10:00 WIB',
        notes: 'Diterima aman oleh satpam.',
      ),
      checkpoints: const [
        ShipmentCheckpoint(
          title: 'Barang Telah Tiba',
          location: 'Jakarta Selatan',
          timestampLabel: 'Hari ini, 10:00 WIB',
        ),
      ],
    );
  }

  group('ProductOrderDetailScreen 05A status rules & modals', () {
    testWidgets('shows EmptyStateView for unknown orderId', (tester) async {
      final controller = createSeededProductOrderController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        buildHarness(
          tester,
          home: ProductOrderDetailScreen(
            orderId: 'unknown-order-999',
            productOrderController: controller,
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(EmptyStateView), findsOneWidget);
      expect(find.textContaining('Tidak Ditemukan'), findsOneWidget);
    });

    testWidgets(
      'PAYMENT_PENDING shows 6h timer, pay CTA, and CancelUnpaidCheckoutModal cancels checkout',
      (tester) async {
        final controller = createSeededProductOrderController();
        addTearDown(controller.dispose);
        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          buildHarness(
            tester,
            pushedRoutes: pushedRoutes,
            home: ProductOrderDetailScreen(
              orderId: 'prd-ord-201',
              productOrderController: controller,
            ),
          ),
        );
        await tester.pump();

        expect(find.text('#PRD-2026-201'), findsOneWidget);
        expect(find.byType(CountdownTimerPill), findsOneWidget);

        await scrollToAndTap(tester, find.text('Bayar Sekarang'));
        await tester.pumpAndSettle();
        expect(pushedRoutes, contains(RouteNames.productPayment('chk-201')));

        await tester.pageBack();
        await tester.pumpAndSettle();

        await scrollToAndTap(tester, find.text('Batalkan Checkout'));
        await tester.pumpAndSettle();
        expect(find.byType(CancelUnpaidCheckoutModal), findsOneWidget);

        await tapInSheet(
          tester,
          find.text('Ingin ubah produk atau alamat pengiriman'),
        );
        await tester.pump();
        await tapInSheet(tester, find.text('Konfirmasi Batalkan'));
        await tester.pumpAndSettle();

        final updated = controller.findOrderById('prd-ord-201')!;
        expect(updated.canonicalStatus, CanonicalOrderStatus.cancelled);
        expect(
          controller.findCheckoutById('chk-201')?.paymentStatus,
          CheckoutPaymentStatus.cancelled,
        );
      },
    );

    testWidgets(
      'unpaid order past 6h deadline displays EXPIRED / DIBATALKAN',
      (tester) async {
        final now = DateTime.now();
        final expiredOrder = MockProductOrders05a.createInitialOrders().first
            .copyWith(paymentDeadline: now.subtract(const Duration(minutes: 5)));
        final controller = ProductOrderController(
          initialOrders: [expiredOrder],
          initialCheckouts: MockProductOrders05a.createInitialCheckouts(),
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(
            tester,
            home: ProductOrderDetailScreen(
              orderId: expiredOrder.id,
              productOrderController: controller,
            ),
          ),
        );
        await tester.pump();

        expect(find.textContaining('EXPIRED / DIBATALKAN'), findsWidgets);
      },
    );

    testWidgets(
      'CONFIRMED order CancelConfirmedModal credits 100% refund to SPayWalletController',
      (tester) async {
        final spay = createSeededSPayWalletController();
        final controller = createSeededProductOrderController(spayWalletController: spay);
        addTearDown(controller.dispose);
        addTearDown(spay.dispose);

        final initialBalance = spay.availableBalance;
        controller.verifyCheckoutPayment('chk-201');
        final order = controller.findOrderById('prd-ord-201')!;
        expect(order.canonicalStatus, CanonicalOrderStatus.confirmed);

        await tester.pumpWidget(
          buildHarness(
            tester,
            home: ProductOrderDetailScreen(
              orderId: 'prd-ord-201',
              productOrderController: controller,
            ),
          ),
        );
        await tester.pump();

        await scrollToAndTap(tester, find.textContaining('Batalkan Pesanan'));
        await tester.pumpAndSettle();
        expect(find.byType(CancelConfirmedModal), findsOneWidget);

        await tapInSheet(tester, find.text('Salah pilih varian / ukuran'));
        await tester.pump();
        await tapInSheet(tester, find.text('Konfirmasi Pembatalan'));
        await tester.pumpAndSettle();

        final updated = controller.findOrderById('prd-ord-201')!;
        expect(updated.canonicalStatus, CanonicalOrderStatus.cancelled);
        expect(updated.refundStatus, 'SUCCEEDED');
        expect(spay.availableBalance, initialBalance + order.totalAmount);
        await tester.drag(find.byType(ListView).first, const Offset(0, 1400));
        await tester.pumpAndSettle();
        expect(find.textContaining('SUCCEEDED'), findsWidgets);
      },
    );

    testWidgets(
      'PROCESSING order RequestCancellationModal displays 12h SLA and flags request pending',
      (tester) async {
        final controller = createSeededProductOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(
            tester,
            home: ProductOrderDetailScreen(
              orderId: 'prd-ord-202',
              productOrderController: controller,
            ),
          ),
        );
        await tester.pump();

        await scrollToAndTap(tester, find.text('Ajukan Pembatalan'));
        await tester.pumpAndSettle();
        expect(find.byType(RequestCancellationModal), findsOneWidget);
        expect(find.textContaining('12 jam operasional'), findsWidgets);

        await tapInSheet(tester, find.text('Perlu ubah jadwal atau alamat'));
        await tester.pump();
        await tapInSheet(tester, find.text('Kirim Pengajuan Batal'));
        await tester.pumpAndSettle();

        final updated = controller.findOrderById('prd-ord-202')!;
        expect(updated.cancellationRequestPending, isTrue);
        await tester.drag(find.byType(ListView).first, const Offset(0, 1400));
        await tester.pumpAndSettle();
        expect(find.textContaining('12 jam operasional'), findsWidgets);
      },
    );

    testWidgets(
      'DELIVERING order closes cancellation and TrackingModal navigates to ShipmentTrackingScreen',
      (tester) async {
        final controller = createSeededProductOrderController();
        addTearDown(controller.dispose);
        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          buildHarness(
            tester,
            pushedRoutes: pushedRoutes,
            home: ProductOrderDetailScreen(
              orderId: 'prd-ord-203',
              productOrderController: controller,
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Batalkan Checkout'), findsNothing);
        expect(find.text('Ajukan Pembatalan'), findsNothing);
        await tester.scrollUntilVisible(
          find.textContaining('Pembatalan ditutup'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.textContaining('Pembatalan ditutup'), findsOneWidget);

        await scrollToAndTap(
          tester,
          find.descendant(
            of: find.byType(ProductOrderActionsSection),
            matching: find.text('Lacak Manifest'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(TrackingModal), findsOneWidget);
        expect(
          find.textContaining('Kurir Dalam Perjalanan Menuju Alamat Anda'),
          findsWidgets,
        );

        await tapInSheet(tester, find.text('Lihat Tracking Lengkap'));
        await tester.pumpAndSettle();
        expect(pushedRoutes, contains(RouteNames.shipmentTracking('shp-203')));
      },
    );

    testWidgets(
      'DELIVERED order shows 48h timer, 4-photo POD Lightbox viewer, and ConfirmDeliveredModal -> COMPLETED',
      (tester) async {
        final controller = createSeededProductOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(
            tester,
            home: ProductOrderDetailScreen(
              orderId: 'prd-ord-204',
              productOrderController: controller,
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(CountdownTimerPill), findsOneWidget);
        await tester.scrollUntilVisible(
          find.byType(PodGalleryCard),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pump();
        expect(find.byType(PodGalleryCard), findsOneWidget);
        expect(find.text('pod_paket_depan.jpg'), findsOneWidget);
        expect(find.text('pod_lokasi_rumah.jpg'), findsOneWidget);

        await scrollToAndTap(tester, find.text('pod_paket_depan.jpg'));
        await tester.pumpAndSettle();

        expect(find.byType(Dialog), findsOneWidget);
        expect(find.text('1 / 4'), findsOneWidget);

        final nextBtn = find.byTooltip('Foto Berikutnya');
        expect(nextBtn, findsOneWidget);
        await tester.tap(nextBtn);
        await tester.pumpAndSettle();
        expect(find.text('2 / 4'), findsOneWidget);

        final closeBtn = find.byTooltip('Tutup Lightbox');
        expect(tester.getSize(closeBtn).height, greaterThanOrEqualTo(48));
        await tester.tap(closeBtn);
        await tester.pumpAndSettle();
        expect(find.byType(Dialog), findsNothing);

        await scrollToAndTap(
          tester,
          find.text('Konfirmasi Pesanan Diterima'),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ConfirmDeliveredModal), findsOneWidget);

        await tapInSheet(tester, find.text('Ya, Barang Sudah Diterima'));
        await tester.pumpAndSettle();

        expect(
          controller.findOrderById('prd-ord-204')?.canonicalStatus,
          CanonicalOrderStatus.completed,
        );
      },
    );

    testWidgets(
      'COMPLETED order supports OrderReviewModal (48dp stars), ReceiptModal, and WarrantyClaimModal',
      (tester) async {
        final controller = createSeededProductOrderController();
        addTearDown(controller.dispose);
        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          buildHarness(
            tester,
            pushedRoutes: pushedRoutes,
            home: ProductOrderDetailScreen(
              orderId: 'prd-ord-207',
              productOrderController: controller,
            ),
          ),
        );
        await tester.pump();

        // ReceiptModal
        await scrollToAndTap(tester, find.text('Lihat Struk Digital'));
        await tester.pumpAndSettle();
        expect(find.byType(ReceiptModal), findsOneWidget);
        expect(find.text('STATUS: LUNAS'), findsOneWidget);
        await tapInSheet(tester, find.text('Tutup'));
        await tester.pumpAndSettle();

        // OrderReviewModal (48dp star touch target) via Sticky Bar
        await tester.tap(
          find.descendant(
            of: find.byType(ProductOrderStickyBar),
            matching: find.text('Beri Ulasan'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(OrderReviewModal), findsOneWidget);
        final star4 = find.byTooltip('Bintang 4');
        expect(tester.getSize(star4).width, greaterThanOrEqualTo(48));
        expect(tester.getSize(star4).height, greaterThanOrEqualTo(48));
        await tester.tap(star4);
        await tester.pump();
        await tapInSheet(tester, find.text('Kirim Ulasan'));
        await tester.pumpAndSettle();

        expect(controller.findOrderById('prd-ord-207')?.customerRating, 4);
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        // WarrantyClaimModal
        await scrollToAndTap(
          tester,
          find.descendant(
            of: find.byType(ProductOrderActionsSection),
            matching: find.text('Ajukan Klaim Garansi'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(WarrantyClaimModal), findsOneWidget);

        await tester.enterText(
          find.byType(TextFormField).last,
          'Pompa ban tiba-tiba tidak menyala setelah 2 kali pakai.',
        );
        await tester.pumpAndSettle();
        final submitWarrantyBtn = find.descendant(
          of: find.byType(WarrantyClaimModal),
          matching: find.text('Ajukan Klaim Garansi'),
        );
        await tester.ensureVisible(submitWarrantyBtn);
        await tester.pumpAndSettle();
        await tester.tap(submitWarrantyBtn);
        await tester.pumpAndSettle();

        expect(
          controller.findOrderById('prd-ord-207')?.warrantyClaimId,
          isNotNull,
        );
      },
    );
  });

  group('ProductReturnModal validation, clamping, 3-photo cap & submission', () {
    testWidgets(
      'enforces item selection, quantity clamping, >=10 char description, 3-photo cap, and REFUND submission',
      (tester) async {
        final spay = createSeededSPayWalletController();
        final order = buildDeliveredMultiQtyOrder();
        final controller = ProductOrderController(
          spayWalletController: spay,
          initialOrders: [order],
          initialCheckouts: const [],
        );
        addTearDown(controller.dispose);
        addTearDown(spay.dispose);

        await tester.pumpWidget(
          buildHarness(
            tester,
            home: ProductOrderDetailScreen(
              orderId: order.id,
              productOrderController: controller,
            ),
          ),
        );
        await tester.pump();

        await scrollToAndTap(tester, find.text('Ajukan Retur Barang'));
        await tester.pumpAndSettle();
        expect(find.byType(ProductReturnModal), findsOneWidget);

        // Increment quantity twice on first item (max qty=2 when only item 1 selected)
        final plusBtn = find.byTooltip('Tambah Jumlah Retur');
        final minusBtn = find.byTooltip('Kurangi Jumlah Retur');
        await tapInSheet(tester, plusBtn);
        await tester.pump();
        await tapInSheet(tester, plusBtn);
        await tester.pump();
        expect(find.text('2'), findsOneWidget); // clamped at 2

        await tapInSheet(tester, minusBtn);
        await tester.pump();
        await tapInSheet(tester, minusBtn);
        await tester.pump();
        expect(find.text('1'), findsOneWidget); // clamped at 1

        // Description < 10 chars rejected
        await tester.enterText(find.byType(TextFormField).last, 'Rusak');
        await tapInSheet(tester, find.text('Kirim Pengajuan Retur'));
        await tester.pumpAndSettle();
        expect(find.textContaining('minimal 10 karakter'), findsOneWidget);
        expect(controller.findOrderById(order.id)?.returnRecord, isNull);

        // 3-photo cap enforcement
        final addPhotoBtn = find.textContaining('Tambah Foto Bukti');
        await tapInSheet(tester, addPhotoBtn);
        await tester.pump();
        await tapInSheet(tester, addPhotoBtn);
        await tester.pump();
        await tapInSheet(tester, addPhotoBtn);
        await tester.pump();
        expect(find.textContaining('Maksimal 3 foto'), findsOneWidget);

        // Enter valid >= 10 char description and submit REFUND
        await tester.enterText(
          find.byType(TextFormField).last,
          'Tuas MCB patah di dalam kemasan tersegel saat dibuka.',
        );
        await tapInSheet(tester, find.text('Kirim Pengajuan Retur'));
        await tester.pumpAndSettle();

        final updated = controller.findOrderById(order.id)!;
        expect(updated.returnRecord, isNotNull);
        expect(updated.returnRecord!.chosenSolution, 'REFUND');
        expect(updated.returnRecord!.photoLabels.length, 3);
        expect(updated.refundStatus, 'PENDING');
        expect(spay.pendingRefundTotal, greaterThan(0));
      },
    );
  });

  group('ShipmentTrackingScreen (CUST-20)', () {
    testWidgets(
      'displays courier, copyable tracking code, manifest timeline, simulates step advance to POD, and handles unknown ID',
      (tester) async {
        final controller = createSeededProductOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(
            tester,
            home: ShipmentTrackingScreen(
              shipmentId: 'unknown-shp',
              productOrderController: controller,
            ),
          ),
        );
        await tester.pump();
        expect(find.byType(EmptyStateView), findsOneWidget);

        await tester.pumpWidget(
          buildHarness(
            tester,
            home: ShipmentTrackingScreen(
              shipmentId: 'shp-203',
              productOrderController: controller,
            ),
          ),
        );
        await tester.pump();

        expect(find.text('GoSend Instant'), findsOneWidget);
        expect(find.text('GS-JKT-99124'), findsOneWidget);
        expect(find.byType(ShipmentManifestTimeline), findsOneWidget);

        await tester.tap(find.byTooltip('Salin Nomor Resi'));
        await tester.pump();
        expect(copiedValues, contains('GS-JKT-99124'));

        await scrollToAndTap(
          tester,
          find.text('Simulasikan Langkah Pengiriman Berikutnya'),
        );
        await tester.pumpAndSettle();

        final updated = controller.findOrderById('prd-ord-203')!;
        expect(updated.canonicalStatus, CanonicalOrderStatus.delivered);
        expect(updated.pod, isNotNull);
        expect(find.byType(PodGalleryCard), findsOneWidget);
      },
    );
  });

  group('360px + 1.3x textScaler Dark Mode overflow safety', () {
    testWidgets(
      'renders ProductOrderDetailScreen, Lightbox, ProductReturnModal, and ShipmentTrackingScreen with zero overflow',
      (tester) async {
        final controller = createSeededProductOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(
            tester,
            width: 360,
            height: 780,
            textScale: 1.3,
            theme: AppTheme.dark(),
            home: ProductOrderDetailScreen(
              orderId: 'prd-ord-204',
              productOrderController: controller,
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);

        await scrollToAndTap(tester, find.text('pod_paket_depan.jpg'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.byTooltip('Tutup Lightbox'));
        await tester.pumpAndSettle();

        await scrollToAndTap(tester, find.text('Ajukan Retur Barang'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tapInSheet(tester, find.byTooltip('Tutup'));
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          buildHarness(
            tester,
            width: 360,
            height: 780,
            textScale: 1.3,
            theme: AppTheme.dark(),
            home: ShipmentTrackingScreen(
              shipmentId: 'shp-204',
              productOrderController: controller,
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
