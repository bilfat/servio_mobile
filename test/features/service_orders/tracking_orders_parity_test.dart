import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fixtures/test_seeded_controllers.dart';

import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/core/utils/date_formatter.dart';
import '../../fixtures/mock_product_orders_05a.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/product_orders/controllers/product_order_controller.dart';
import 'package:servio_mobile/features/product_orders/models/product_order_models.dart';
import 'package:servio_mobile/features/product_orders/screens/product_order_detail_screen.dart';
import 'package:servio_mobile/features/product_orders/screens/shipment_tracking_screen.dart';
import 'package:servio_mobile/features/product_orders/widgets/product_order_sticky_bar.dart';
import 'package:servio_mobile/features/service_orders/models/product_order_summary_model.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/screens/live_service_tracking_screen.dart';
import 'package:servio_mobile/features/service_orders/screens/orders_hub_tab.dart';
import 'package:servio_mobile/features/service_orders/screens/quotation_review_screen.dart';
import 'package:servio_mobile/features/service_orders/screens/service_order_detail_screen.dart';
import 'package:servio_mobile/features/service_orders/widgets/complete_summary_sheet.dart';
import 'package:servio_mobile/features/service_orders/widgets/order_status_tabs.dart';
import 'package:servio_mobile/features/service_orders/widgets/reschedule_proposal_sheet.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_legacy_sheets.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_order_timeline_address_section.dart';
import 'package:servio_mobile/shared/services/osrm_route_service.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:servio_mobile/shared/widgets/servio_photo_preview_art.dart';
import 'package:servio_mobile/shared/widgets/servio_route_map_card.dart';

class _ParityTileProvider extends TileProvider {
  _ParityTileProvider() : super(headers: <String, String>{});

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    return MemoryImage(TileProvider.transparentImage);
  }
}

void main() {
  final copiedValues = <String>[];

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    ServioRouteMapCard.debugTileProvider = _ParityTileProvider();
    ServioRouteMapCard.debugRouteFetcher = (from, to) async => OsrmRouteResult(
          points: <LatLng>[from, to],
          distanceKm: 3.4,
          durationMinutes: 12,
          isFallbackStraightLine: false,
        );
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
    ServioRouteMapCard.debugTileProvider = null;
    ServioRouteMapCard.debugRouteFetcher = null;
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
            builder: (_) => Scaffold(body: Text('Route: ${settings.name}')),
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

  group('1. LiveServiceTrackingScreen Parity', () {
    testWidgets(
      'supports Refresh button, ServioRouteMapCard, and 15s auto-refresh toggle',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(
            tester,
            home: LiveServiceTrackingScreen(
              orderId: 'ord-104',
              serviceOrderController: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ServioRouteMapCard), findsOneWidget);
        expect(find.textContaining('Lat:'), findsNothing);
        expect(find.textContaining('Sinyal GPS'), findsNothing);
        expect(find.byKey(const Key('tracking_last_updated_pill')), findsOneWidget);

        // Manual AppBar Refresh keeps status synced cleanly
        await tester.tap(find.byKey(const Key('tracking_refresh_button')));
        await tester.pump(const Duration(milliseconds: 200));
        expect(
          controller.findOrderById('ord-104')!.trackingDistanceKm,
          closeTo(3.2, 0.01),
        );
        FloatingToast.dismiss();
        await tester.pump();

        // Auto-refresh starts active at 15s -> tick 15s updates distance
        await tester.pump(const Duration(seconds: 15));
        expect(
          controller.findOrderById('ord-104')!.trackingDistanceKm,
          closeTo(3.0, 0.01),
        );

        // Toggle pauses auto-refresh -> next 15s leaves distance unchanged
        await tester.tap(find.byKey(const Key('tracking_auto_refresh_toggle')));
        await tester.pump();
        await tester.pump(const Duration(seconds: 15));
        expect(
          controller.findOrderById('ord-104')!.trackingDistanceKm,
          closeTo(3.0, 0.01),
        );

        await tester.scrollUntilVisible(
          find.text('Progres Perjalanan'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Progres Perjalanan'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Timeline Layanan'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Timeline Layanan'), findsOneWidget);
      },
    );
  });

  group('2. ShipmentTrackingScreen, GoSend/Kurir Toko, Failed Attempts & Photo Art', () {
    testWidgets(
      'GoSend shp-203 opens Gojek preview sheet & copies URL; shp-207 shows fallback warning',
      (tester) async {
        final controller = createSeededProductOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(
            tester,
            home: ShipmentTrackingScreen(
              shipmentId: 'shp-203',
              productOrderController: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Lacak Pengiriman di Gojek'), findsOneWidget);
        await scrollToAndTap(tester, find.text('Lacak Pengiriman di Gojek'));
        await tester.pumpAndSettle();

        expect(find.text('Pratinjau Pelacakan GoSend'), findsOneWidget);
        expect(
          find.textContaining('https://gosend.gojek.com/track/GS-JKT-99124'),
          findsOneWidget,
        );

        await tester.tap(find.text('Salin Link GoSend'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(
          copiedValues,
          contains('https://gosend.gojek.com/track/GS-JKT-99124'),
        );
        FloatingToast.dismiss();
        await tester.pumpAndSettle();

        // shp-207 (GoSend without trackingUrl) -> amber fallback
        await tester.pumpWidget(
          buildHarness(
            tester,
            home: ShipmentTrackingScreen(
              key: const ValueKey('shp-207'),
              shipmentId: 'shp-207',
              productOrderController: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Link pelacakan belum tersedia'), findsOneWidget);
      },
    );

    testWidgets(
      'Kurir Toko shp-204 renders No-GPS notice, Telepon/WA Driver dialogs, Failed Attempts & PhotoArt',
      (tester) async {
        final controller = createSeededProductOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(
            tester,
            home: ShipmentTrackingScreen(
              shipmentId: 'shp-204',
              productOrderController: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Pengiriman Sendiri Tanpa GPS'), findsOneWidget);
        expect(find.text('Telepon Driver'), findsOneWidget);
        expect(find.text('WhatsApp Driver'), findsOneWidget);

        await scrollToAndTap(tester, find.text('Telepon Driver'));
        await tester.pumpAndSettle();
        expect(find.text('Telepon Driver Toko'), findsOneWidget);
        await tester.tap(find.text('Salin Nomor Driver'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(copiedValues, contains('0815-7744-2200'));
        FloatingToast.dismiss();
        await tester.pumpAndSettle();

        // Failed attempts + ServioPhotoPreviewArt in PodGalleryCard
        await tester.scrollUntilVisible(
          find.text('Riwayat Percobaan Pengiriman'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Riwayat Percobaan Pengiriman'), findsOneWidget);
        expect(find.text('Penerima tidak berada di lokasi'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.byType(ServioPhotoPreviewArt).first,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byType(ServioPhotoPreviewArt), findsWidgets);
      },
    );
  });

  group('3. OrdersHubTab Search, Refresh, Reply Badges & ProductOrderCard', () {
    testWidgets(
      'searches across orderNumber/title/resi, refreshes with shimmer, shows reply badges, SLA & Chat Toko',
      (tester) async {
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final serviceController = createSeededServiceOrderController();
        final productController = createSeededProductOrderController();
        addTearDown(() {
          session.dispose();
          serviceController.dispose();
          productController.dispose();
        });
        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          buildHarness(
            tester,
            pushedRoutes: pushedRoutes,
            home: Scaffold(
              body: OrdersHubTab(
                session: session,
                serviceOrderController: serviceController,
                productOrderController: productController,
                initialDomain: OrderHubDomain.service,
                initialServiceTab: ServiceOrderHubTab.selesai,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // ord-101 has partnerReviewReply -> Ada Balasan Penyedia
        expect(find.text('Ada Balasan Penyedia'), findsOneWidget);

        // Search by order number / provider
        await tester.enterText(
          find.byKey(const Key('orders_hub_search_field')),
          'OtoCare',
        );
        await tester.pumpAndSettle();
        expect(find.text('#SRV-2026-101'), findsOneWidget);
        expect(find.text('#SRV-2026-102'), findsNothing);

        // Reset search via clear icon
        await tester.tap(find.byTooltip('Bersihkan pencarian'));
        await tester.pumpAndSettle();
        expect(find.text('#SRV-2026-102'), findsOneWidget);

        // Manual refresh button triggers shimmer then toast
        await tester.tap(find.byKey(const Key('orders_hub_refresh_button')));
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('Memuat...'), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        FloatingToast.dismiss();

        // Switch to Pesanan Barang -> Belum Bayar (shows 6h SLA + Chat Toko)
        await tester.tap(find.byKey(const Key('orders_domain_product')));
        await tester.pumpAndSettle();
        expect(find.textContaining('6 Jam'), findsWidgets);
        expect(find.text('Chat Toko'), findsWidgets);

        await tester.tap(find.text('Chat Toko').first);
        await tester.pumpAndSettle();
        expect(pushedRoutes, contains(startsWith(RouteNames.chat)));
        Navigator.of(
          tester.element(find.textContaining('Route: ${RouteNames.chat}')),
        ).pop();
        await tester.pumpAndSettle();

        // Search by resi in Pesanan Barang -> Selesai (prd-ord-205)
        final selesaiTab = find.descendant(
          of: find.byType(OrderStatusTabs),
          matching: find.text('Selesai'),
        );
        await tester.ensureVisible(selesaiTab);
        await tester.tap(selesaiTab);
        await tester.pumpAndSettle();
        expect(find.text('Ada Balasan Toko'), findsOneWidget);
        expect(find.text('4 Foto POD'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('orders_hub_search_field')),
          'GS-JKT-77410',
        );
        await tester.pumpAndSettle();
        expect(find.text('#PRD-2026-205'), findsOneWidget);
      },
    );
  });

  group('4. Detail 05B & Detail 05A Parity', () {
    testWidgets(
      'CompleteSummarySheet renders Section I Pembatalan & Refund 100% S-Pay on cancelled order',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);
        final cancelledOrder = controller.findOrderById('ord-103')!;

        await tester.pumpWidget(
          buildHarness(
            tester,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => showCompleteSummarySheet(
                      context,
                      order: cancelledOrder,
                    ),
                    child: const Text('Buka Summary'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Buka Summary'));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Pembatalan & Refund'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(find.text('Pembatalan & Refund'));
        await tester.pumpAndSettle();

        expect(
          find.text('I. Pembatalan & Refund 100% S-Pay'),
          findsOneWidget,
        );
        expect(
          find.text('Refund 100% Berhasil ke S-Pay Pelanggan'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'QuotationReviewScreen exposes separate Tolak Kuotasi rejecting quotation & order',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(
            tester,
            home: QuotationReviewScreen(
              quotationId: 'qt-108',
              serviceOrderController: controller,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));

        await tester.scrollUntilVisible(
          find.text('Minta Revisi'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Minta Revisi'), findsOneWidget);
        expect(find.text('Tolak Kuotasi'), findsOneWidget);

        await scrollToAndTap(tester, find.text('Tolak Kuotasi'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField).first,
          'Harga melebihi anggaran yang disiapkan.',
        );
        await tester.pumpAndSettle();
        final confirmRejectBtn = find.text('Konfirmasi Tolak Kuotasi');
        await tester.scrollUntilVisible(
          confirmRejectBtn,
          150,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.ensureVisible(confirmRejectBtn);
        await tester.pumpAndSettle();
        await tester.tap(confirmRejectBtn);
        await tester.pumpAndSettle();

        expect(
          controller.findQuotationById('qt-108')!.status,
          QuotationStatus.rejected,
        );
        expect(
          controller.findOrderById('ord-108')!.subStatus,
          ServiceOrderSubStatus.cancelledPriceRejected,
        );
      },
    );

    testWidgets(
      'RESCHEDULE_PROPOSED supports interactive Customer Accept & Reject Reschedule',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);
        controller.proposeReschedule(
          'ord-107',
          proposedDateLabel: 'Lusa, 8 Des 2026',
          proposedTimeLabel: '14:00 WIB',
          reason: 'Teknisi sebelumnya masih menyelesaikan unit lain.',
        );

        await tester.pumpWidget(
          buildHarness(
            tester,
            home: ServiceOrderDetailScreen(
              orderId: 'ord-107',
              serviceOrderController: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ServiceOrderStatusExtras), findsOneWidget);
        expect(find.text('Usulan Jadwal Baru'), findsOneWidget);
        await tester.tap(find.text('Tanggapi Usulan Jadwal'));
        await tester.pumpAndSettle();

        expect(find.byType(RescheduleProposalSheet), findsOneWidget);
        await tester.tap(find.text('Terima Jadwal Baru'));
        await tester.pumpAndSettle();

        final updated = controller.findOrderById('ord-107')!;
        expect(updated.subStatus, ServiceOrderSubStatus.workerAccepted);
        expect(updated.scheduledDateLabel, 'Lusa, 8 Des 2026');
        expect(updated.scheduledTimeLabel, '14:00 WIB');

        // Also test rejectReschedule directly on another proposal
        controller.proposeReschedule(
          'ord-107',
          proposedDateLabel: '10 Des 2026',
          proposedTimeLabel: '16:00 WIB',
          reason: 'Pengalihan slot',
        );
        final rejected = controller.rejectReschedule(
          'ord-107',
          reason: 'Jadwal sore tidak sesuai',
        )!;
        expect(rejected.subStatus, ServiceOrderSubStatus.cancelledBeforeOtw);
        expect(rejected.mainStatus, ServiceOrderMainStatus.cancelled);
      },
    );

    testWidgets(
      'Legacy SRV- banner opens PriceAdjustment, Sparepart Recommendation, Invoice, 6-cat Dispute, and Rebook',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);
        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          buildHarness(
            tester,
            pushedRoutes: pushedRoutes,
            home: ServiceOrderDetailScreen(
              orderId: 'SRV-2026-108',
              serviceOrderController: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. PriceAdjustmentSheet
        await tester.tap(find.text('Penyesuaian Biaya'));
        await tester.pumpAndSettle();
        expect(find.byType(PriceAdjustmentSheet), findsOneWidget);
        await tester.tap(find.text('Setujui Penyesuaian Biaya'));
        await tester.pumpAndSettle();
        FloatingToast.dismiss();

        // 2. Partner Sparepart Recommendation (3 options)
        await tester.tap(find.text('Rekomendasi Sparepart'));
        await tester.pumpAndSettle();
        expect(find.text('Beli Produk Ini (Rp 195.000)'), findsOneWidget);
        expect(find.text('Pilih Toko Lain'), findsOneWidget);
        expect(find.text('Saya Beli Sendiri'), findsOneWidget);
        await tester.tap(find.text('Saya Beli Sendiri'));
        await tester.pumpAndSettle();
        Navigator.of(tester.element(find.byType(PartnerSparepartRecommendationSheet))).pop();
        await tester.pumpAndSettle();
        FloatingToast.dismiss();

        // 3. Official Invoice Modal (INV-...)
        await tester.tap(find.text('Invoice Resmi'));
        await tester.pumpAndSettle();
        expect(find.text('INV-ORD-108'), findsAtLeastNWidgets(1));
        await tester.tap(find.text('Tutup Invoice'));
        await tester.pumpAndSettle();

        // 4. Structured 6-category Dispute Sheet
        await tester.tap(find.text('Laporkan Sengketa'));
        await tester.pumpAndSettle();
        expect(find.textContaining('SERVICE_NOT_COMPLETED'), findsOneWidget);
        expect(find.textContaining('OVERCHARGED'), findsOneWidget);
        await tester.enterText(
          find.byType(TextFormField).first,
          'Hasil kerja masih mengalami kebocoran freon.',
        );
        await scrollToAndTap(
          tester,
          find.text('Kirim Komplain & Bekukan Dana'),
        );
        await tester.pumpAndSettle();
        FloatingToast.dismiss();

        // 5. 1-click Rebook -> /bookings/new?rebookOrderId=ord-108
        await tester.tap(find.text('Pesan Lagi'));
        await tester.pumpAndSettle();
        expect(
          pushedRoutes,
          contains(RouteNames.bookingsNewWith(rebookOrderId: 'ord-108')),
        );
      },
    );

    test(
      'DateFormatter.addOperatingHours(12) honors Mon–Sat 09:00–17:00 excluding Sunday',
      () {
        // Saturday 14:00 + 12h operating hours -> Sat 14..17 (3h), skip Sun, Mon 09..17 (8h), Tue 09..10 (1h)
        final saturdayAfternoon = DateTime(2026, 12, 5, 14, 0);
        final deadline = DateFormatter.addOperatingHours(saturdayAfternoon, 12);
        expect(deadline.weekday, DateTime.tuesday);
        expect(deadline.day, 8);
        expect(deadline.hour, 10);

        // Monday 09:00 + 12h -> Mon 09..17 (8h), Tue 09..13 (4h)
        final mondayMorning = DateTime(2026, 12, 7, 9, 0);
        final monDeadline = DateFormatter.addOperatingHours(mondayMorning, 12);
        expect(monDeadline.weekday, DateTime.tuesday);
        expect(monDeadline.hour, 13);
      },
    );

    testWidgets(
      'ProductOrderDetailScreen renders 12h SLA deadline, Chat Toko, and mediation/return banner',
      (tester) async {
        final afterSales = createSeededAfterSalesController();
        final baseList = MockProductOrders05a.createInitialOrders();
        final processingPending = baseList
            .firstWhere((o) => o.id == 'prd-ord-202')
            .copyWith(cancellationRequestPending: true);
        final returnedOrder = baseList
            .firstWhere((o) => o.id == 'prd-ord-205')
            .copyWith(
              returnRecord: const ProductReturnRecord(
                id: 'ret-777',
                orderId: 'prd-ord-205',
                itemProductIds: ['prd-pcb-kulkas'],
                returnQuantity: 1,
                chosenSolution: 'REFUND',
                reason: 'Unit cacat pabrik',
                description: 'Produk tidak menyala saat uji coba pertama.',
                photoLabels: ['pcb_fault.jpg'],
                status: 'SUBMITTED',
              ),
            );
        final productController = ProductOrderController(
          afterSalesController: afterSales,
          initialOrders: [processingPending, returnedOrder],
        );
        addTearDown(() {
          productController.dispose();
          afterSales.dispose();
        });
        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          buildHarness(
            tester,
            pushedRoutes: pushedRoutes,
            home: ProductOrderDetailScreen(
              orderId: 'prd-ord-202',
              productOrderController: productController,
              afterSalesController: afterSales,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Pengajuan Pembatalan Ditinjau Toko'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.text('Pengajuan Pembatalan Ditinjau Toko'),
          findsOneWidget,
        );
        expect(find.textContaining('Sen–Sab 09:00–17:00'), findsOneWidget);

        await tester.tap(
          find.descendant(
            of: find.byType(ProductOrderStickyBar),
            matching: find.text('Chat Toko'),
          ),
        );
        await tester.pumpAndSettle();
        expect(pushedRoutes, contains(startsWith(RouteNames.chat)));
        Navigator.of(
          tester.element(find.textContaining('Route: ${RouteNames.chat}')),
        ).pop();
        await tester.pumpAndSettle();

        // Returned order shows return & mediation links
        await tester.pumpWidget(
          buildHarness(
            tester,
            pushedRoutes: pushedRoutes,
            home: ProductOrderDetailScreen(
              key: const ValueKey('prd-ord-205-ret'),
              orderId: 'prd-ord-205',
              productOrderController: productController,
              afterSalesController: afterSales,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Pantau Retur'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Pantau Retur'), findsOneWidget);
        expect(find.text('Buka Kasus Mediasi'), findsOneWidget);
      },
    );
  });

  group('5. 360px + 1.3x TextScaler Dark Mode Overflow Checks', () {
    testWidgets(
      'renders all updated Task 4 screens at 360px + 1.3x Dark Mode with zero overflow',
      (tester) async {
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final serviceController = createSeededServiceOrderController();
        final productController = createSeededProductOrderController();
        addTearDown(() {
          session.dispose();
          serviceController.dispose();
          productController.dispose();
        });

        final screens = <Widget>[
          LiveServiceTrackingScreen(
            key: const ValueKey('dark-live-track'),
            orderId: 'ord-104',
            serviceOrderController: serviceController,
          ),
          ShipmentTrackingScreen(
            key: const ValueKey('dark-shp-203'),
            shipmentId: 'shp-203',
            productOrderController: productController,
          ),
          ShipmentTrackingScreen(
            key: const ValueKey('dark-shp-204'),
            shipmentId: 'shp-204',
            productOrderController: productController,
          ),
          Scaffold(
            key: const ValueKey('dark-orders-hub'),
            body: OrdersHubTab(
              session: session,
              serviceOrderController: serviceController,
              productOrderController: productController,
              initialDomain: OrderHubDomain.product,
              initialProductTab: ProductOrderStatus.selesai,
            ),
          ),
          QuotationReviewScreen(
            key: const ValueKey('dark-qt-108'),
            quotationId: 'qt-108',
            serviceOrderController: serviceController,
          ),
          ServiceOrderDetailScreen(
            key: const ValueKey('dark-srv-108'),
            orderId: 'SRV-2026-108',
            serviceOrderController: serviceController,
          ),
          ProductOrderDetailScreen(
            key: const ValueKey('dark-prd-204'),
            orderId: 'prd-ord-204',
            productOrderController: productController,
          ),
        ];

        for (final screen in screens) {
          await tester.pumpWidget(
            buildHarness(
              tester,
              width: 360,
              height: 740,
              textScale: 1.3,
              theme: AppTheme.dark(),
              home: screen,
            ),
          );
          await tester.pump(const Duration(milliseconds: 250));
          expect(
            tester.takeException(),
            isNull,
            reason: 'Overflow on ${screen.key}',
          );
        }
      },
    );
  });
}
