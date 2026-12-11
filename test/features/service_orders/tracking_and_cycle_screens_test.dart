import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fixtures/test_seeded_controllers.dart';

import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/service_orders/controllers/service_order_controller.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_models.dart';
import 'package:servio_mobile/features/service_orders/screens/live_service_tracking_screen.dart';
import 'package:servio_mobile/features/service_orders/screens/proof_review_screen.dart';
import 'package:servio_mobile/features/service_orders/screens/quotation_review_screen.dart';
import 'package:servio_mobile/features/service_orders/screens/service_completion_screen.dart';
import 'package:servio_mobile/features/service_orders/screens/service_payment_screen.dart';
import 'package:servio_mobile/features/service_orders/services/order_jasa_api_service.dart';
import 'package:servio_mobile/features/service_orders/widgets/tracking_status_sections.dart';
import 'package:servio_mobile/shared/services/osrm_route_service.dart';
import 'package:servio_mobile/shared/widgets/countdown_timer_pill.dart';
import 'package:servio_mobile/shared/widgets/empty_state_view.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:servio_mobile/shared/widgets/servio_button.dart';
import 'package:servio_mobile/shared/widgets/servio_route_map_card.dart';

class _TestTileProvider extends TileProvider {
  _TestTileProvider() : super(headers: <String, String>{});

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    return MemoryImage(TileProvider.transparentImage);
  }
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    ServioRouteMapCard.debugTileProvider = _TestTileProvider();
    ServioRouteMapCard.debugRouteFetcher = (from, to) async => OsrmRouteResult(
          points: <LatLng>[from, to],
          distanceKm: 3.4,
          durationMinutes: 12,
          isFallbackStraightLine: false,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') return null;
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

  group('LiveServiceTrackingScreen (CUST-14)', () {
    testWidgets(
      'advances ord-104 OTW -> Dekat Lokasi -> Tiba, copies link, and opens chat',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);
        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          buildHarness(
            tester,
            pushedRoutes: pushedRoutes,
            home: LiveServiceTrackingScreen(
              orderId: 'ord-104',
              serviceOrderController: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ServioRouteMapCard), findsOneWidget);
        expect(find.textContaining('Lat:'), findsNothing);
        expect(find.textContaining('Teknisi Sedang OTW'), findsWidgets);
        expect(find.textContaining('12 menit'), findsWidgets);

        await scrollToAndTap(
          tester,
          find.text('Simulasikan Gerakan Teknisi'),
        );
        await tester.pumpAndSettle();

        expect(
          controller.findOrderById('ord-104')!.trackingStatus,
          TrackingStatus.nearby,
        );
        expect(find.textContaining('Dekat Lokasi Anda'), findsWidgets);
        await tester.drag(find.byType(ListView).first, const Offset(0, 600));
        await tester.pumpAndSettle();
        expect(find.textContaining('3 menit'), findsWidgets);

        FloatingToast.dismiss();
        await tester.pump();
        await scrollToAndTap(
          tester,
          find.text('Simulasikan Gerakan Teknisi'),
        );
        await tester.pumpAndSettle();

        final arrivedOrder = controller.findOrderById('ord-104')!;
        expect(arrivedOrder.trackingStatus, TrackingStatus.arrived);
        expect(arrivedOrder.subStatus, ServiceOrderSubStatus.workerArrived);
        expect(find.textContaining('Teknisi Telah Tiba'), findsWidgets);

        FloatingToast.dismiss();
        await tester.pump();
        await scrollToAndTap(tester, find.text('Salin Link Tracking'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.textContaining('disalin'), findsOneWidget);
        FloatingToast.dismiss();
        await tester.pumpAndSettle();

        await scrollToAndTap(tester, find.text('Chat Teknisi'));
        await tester.pumpAndSettle();
        expect(
          pushedRoutes,
          contains(startsWith(RouteNames.chat)),
        );
      },
    );

    testWidgets(
      'shows inactive telemetry warning on non-tracking order and EmptyStateView on unknown id',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(
            tester,
            home: LiveServiceTrackingScreen(
              orderId: 'ord-102',
              serviceOrderController: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ServioRouteMapCard), findsNothing);
        expect(find.textContaining('Pelacakan Belum Aktif'), findsWidgets);

        await tester.pumpWidget(
          buildHarness(
            tester,
            home: LiveServiceTrackingScreen(
              orderId: 'ord-unknown-999',
              serviceOrderController: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(EmptyStateView), findsOneWidget);
      },
    );

    testWidgets(
      'polls GET /orders/{id}/tracking every 15s, displays delay banner, hides Simulasikan button, and stops on terminal status',
      (tester) async {
        var trackingFetchCount = 0;
        final mockClient = MockClient((req) async {
          if (req.url.path.endsWith('/orders/ord-remote-1/tracking')) {
            trackingFetchCount++;
            final isTerminalPoll = trackingFetchCount >= 2;
            return http.Response(
              jsonEncode(<String, dynamic>{
                'success': true,
                'data': <String, dynamic>{
                  'order_id': 'ord-remote-1',
                  'order_no': '#SRV-2026-R01',
                  'status': isTerminalPoll
                      ? 'COMPLETED_NORMAL'
                      : 'WORKER_ON_THE_WAY',
                  'worker_location': <String, dynamic>{
                    'lat': -6.2625,
                    'lng': 106.8125,
                    'updated_at': '2026-12-11T10:05:00Z',
                  },
                  'destination': <String, dynamic>{
                    'lat': -6.2750,
                    'lng': 106.8250,
                    'address': 'Jl. Kemang Raya No. 88',
                  },
                  'eta_minutes': isTerminalPoll ? 0 : 18,
                  'distance_km': isTerminalPoll ? 0.0 : 4.5,
                  'delay': isTerminalPoll
                      ? null
                      : <String, dynamic>{
                          'minutes': 20,
                          'reason': 'Macet parah di tol',
                          'delayed_at': '2026-12-11T10:00:00Z',
                        },
                },
              }),
              200,
            );
          }
          if (req.url.path.endsWith('/orders/ord-remote-1/timeline')) {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'success': true,
                'data': <String, dynamic>{
                  'tracking_status': 'DEPARTED',
                  'timeline': const <Map<String, dynamic>>[],
                },
              }),
              200,
            );
          }
          return http.Response('{"success":true,"data":{}}', 200);
        });

        final apiService = OrderJasaApiService(
          client: ApiClient(httpClient: mockClient, tokenStorage: TokenStorage()),
          baseUrl: 'http://127.0.0.1:8007/api/v1/order-jasa',
        );
        final baseOrder = createSeededServiceOrderController()
            .findOrderById('ord-104')!;
        final remoteOrder = ServiceOrderModel(
          id: 'ord-remote-1',
          orderNumber: '#SRV-2026-R01',
          mainStatus: ServiceOrderMainStatus.inProgress,
          subStatus: ServiceOrderSubStatus.workerOtw,
          serviceId: baseOrder.serviceId,
          serviceTitle: baseOrder.serviceTitle,
          providerId: baseOrder.providerId,
          providerName: baseOrder.providerName,
          workerId: 'wrk-1',
          workerName: baseOrder.workerName,
          brand: baseOrder.brand,
          issueDetails: baseOrder.issueDetails,
          addressStreet: 'Jl. Kemang Raya No. 88',
          cityCode: baseOrder.cityCode,
          cityLabel: baseOrder.cityLabel,
          scheduleMode: baseOrder.scheduleMode,
          scheduledDateLabel: baseOrder.scheduledDateLabel,
          scheduledTimeLabel: baseOrder.scheduledTimeLabel,
          surveyFee: 0,
          isSurveyPaid: true,
          trackingActive: true,
          trackingStatus: TrackingStatus.departed,
          trackingEtaMinutes: 15,
          trackingDistanceKm: 4.0,
          trackingLat: -6.2615,
          trackingLng: 106.8106,
          destinationLat: -6.2750,
          destinationLng: 106.8250,
        );
        final controller = ServiceOrderController(
          apiService: apiService,
          canUseRemote: () => true,
          initialOrders: <ServiceOrderModel>[remoteOrder],
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(
            tester,
            home: LiveServiceTrackingScreen(
              orderId: 'ord-remote-1',
              serviceOrderController: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(trackingFetchCount, 1);
        expect(find.byType(ServioRouteMapCard), findsOneWidget);
        expect(find.text('Simulasikan Gerakan Teknisi'), findsNothing);
        expect(find.textContaining('+20 menit'), findsWidgets);
        expect(find.textContaining('Macet parah di tol'), findsWidgets);
        expect(find.textContaining('4.5 km'), findsWidgets);

        // Advance 15 seconds -> triggers poll #2 returning COMPLETED_NORMAL
        await tester.pump(const Duration(seconds: 15));
        await tester.pumpAndSettle();

        expect(trackingFetchCount, 2);
        expect(
          controller.findOrderById('ord-remote-1')!.subStatus,
          ServiceOrderSubStatus.completedNormal,
        );
        expect(find.textContaining('Pelacakan Belum Aktif'), findsWidgets);

        // Advance another 30 seconds -> timer must have stopped on terminal status
        await tester.pump(const Duration(seconds: 30));
        await tester.pump();
        expect(trackingFetchCount, 2);
      },
    );

    testWidgets(
      'active workerOtw order with trackingLat 0 & trackingLng 0 renders ServioRouteMapCard and waiting GPS banner',
      (tester) async {
        final seeded = createSeededServiceOrderController();
        final baseOrder = seeded.findOrderById('ord-104')!;
        seeded.dispose();

        final waitingOrder = baseOrder.copyWith(
          trackingActive: true,
          trackingStatus: TrackingStatus.departed,
          trackingLat: 0,
          trackingLng: 0,
          destinationLat: -6.2750,
          destinationLng: 106.8250,
        );
        final controller = ServiceOrderController(
          initialOrders: <ServiceOrderModel>[waitingOrder],
        );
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
        expect(
          find.byKey(const Key('tracking_waiting_gps_banner')),
          findsOneWidget,
        );
        expect(
          find.textContaining('Menunggu koordinat GPS'),
          findsOneWidget,
        );
        expect(find.byType(InactiveTelemetryBanner), findsNothing);
      },
    );
  });

  group('QuotationReviewScreen (CUST-15)', () {
    testWidgets(
      'displays surveyFeeDeduction, validates negoNote >= 5 chars, and negotiates',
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

        expect(find.byType(CountdownTimerPill), findsOneWidget);
        expect(find.textContaining('Rp 45.000'), findsWidgets);
        expect(find.textContaining('Rp 570.000'), findsWidgets);

        await scrollToAndTap(tester, find.text('Minta Revisi'));
        await tester.pump(const Duration(milliseconds: 300));

        // Submit < 5 chars -> blocked
        await tester.enterText(find.byType(TextFormField).first, 'Hai');
        await tester.pump(const Duration(milliseconds: 300));
        await tester.ensureVisible(find.text('Kirim Negosiasi'));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(find.text('Kirim Negosiasi'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.textContaining('minimal 5 karakter'), findsOneWidget);
        expect(
          controller.findQuotationById('qt-108')!.status,
          QuotationStatus.pendingCustomer,
        );

        // Submit >= 5 chars -> succeeds
        await tester.enterText(
          find.byType(TextFormField).first,
          'Mohon diskon jasa pemasangan modul PCB.',
        );
        await tester.ensureVisible(find.text('Kirim Negosiasi'));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(find.text('Kirim Negosiasi'));
        await tester.pump(const Duration(milliseconds: 300));

        final updated = controller.findQuotationById('qt-108')!;
        expect(updated.status, QuotationStatus.negotiating);
        expect(updated.negoNote, 'Mohon diskon jasa pemasangan modul PCB.');
        await tester.scrollUntilVisible(
          find.text('Dalam Negosiasi'),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Dalam Negosiasi'), findsOneWidget);
      },
    );

    testWidgets(
      'accepts quotation qt-108 and routes to /payments/ord-108',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);
        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          buildHarness(
            tester,
            pushedRoutes: pushedRoutes,
            home: QuotationReviewScreen(
              quotationId: 'qt-108',
              serviceOrderController: controller,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));

        await scrollToAndTap(tester, find.text('Terima Kuotasi'));
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          controller.findQuotationById('qt-108')!.status,
          QuotationStatus.accepted,
        );
        expect(pushedRoutes, contains(RouteNames.servicePayment('ord-108')));
      },
    );

    testWidgets(
      'resolves by orderId fallback and disables CTAs on non-pending qt-106',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(
            tester,
            home: QuotationReviewScreen(
              quotationId: 'ord-108',
              serviceOrderController: controller,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.textContaining('#SRV-2026-108'), findsOneWidget);

        await tester.pumpWidget(
          buildHarness(
            tester,
            home: QuotationReviewScreen(
              key: const ValueKey('qt-106-non-pending'),
              quotationId: 'qt-106',
              serviceOrderController: controller,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('Disetujui'), findsWidgets);
        expect(find.byType(CountdownTimerPill), findsNothing);
        await scrollToAndTap(tester, find.text('Terima Kuotasi'));
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('Route: /payments/ord-106'), findsNothing);
      },
    );
  });

  group('ProofReviewScreen (CUST-15)', () {
    testWidgets(
      'filters Semua | Before | After, renders testedParameters & SOP, validates revisionNotes, and approves',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);
        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          buildHarness(
            tester,
            pushedRoutes: pushedRoutes,
            home: ProofReviewScreen(
              orderId: 'ord-109',
              serviceOrderController: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('before_suhu_26c.jpg'), findsOneWidget);
        expect(find.text('after_suhu_13c.jpg'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Tekanan Refrigeran R32'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Tekanan Refrigeran R32'), findsOneWidget);
        expect(find.text('145 PSI'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Vakum jalur refrigeran sebelum pengisian'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.text('Vakum jalur refrigeran sebelum pengisian'),
          findsOneWidget,
        );

        // Scroll back to filter pills
        await tester.scrollUntilVisible(
          find.text('Before'),
          -200,
          scrollable: find.byType(Scrollable).first,
        );

        // Filter Before
        await tester.tap(find.text('Before'));
        await tester.pumpAndSettle();
        expect(find.text('before_suhu_26c.jpg'), findsOneWidget);
        expect(find.text('after_suhu_13c.jpg'), findsNothing);

        // Filter After
        await tester.tap(find.text('After'));
        await tester.pumpAndSettle();
        expect(find.text('before_suhu_26c.jpg'), findsNothing);
        expect(find.text('after_suhu_13c.jpg'), findsOneWidget);

        // Filter Semua
        await tester.tap(find.text('Semua'));
        await tester.pumpAndSettle();
        expect(find.text('before_suhu_26c.jpg'), findsOneWidget);
        expect(find.text('after_suhu_13c.jpg'), findsOneWidget);

        // Minta Revisi validation (< 5 chars blocked, >= 5 chars succeeds)
        await scrollToAndTap(tester, find.text('Minta Revisi'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextFormField).first, 'Kur');
        await tester.tap(find.text('Kirim Permintaan Revisi'));
        await tester.pumpAndSettle();
        expect(find.textContaining('minimal 5 karakter'), findsOneWidget);

        await tester.enterText(
          find.byType(TextFormField).first,
          'Mohon lampirkan foto drainase setelah pembersihan.',
        );
        await tester.tap(find.text('Kirim Permintaan Revisi'));
        await tester.pumpAndSettle();

        expect(
          controller.findProofReviewByOrderId('ord-109')!.proof.status,
          ProofReviewStatus.revisionRequested,
        );
        expect(
          controller.findProofReviewByOrderId('ord-109')!.proof.revisionNotes,
          'Mohon lampirkan foto drainase setelah pembersihan.',
        );

        // Setujui Bukti -> routes to /completion/ord-109
        FloatingToast.dismiss();
        await tester.pump();
        await scrollToAndTap(tester, find.text('Setujui Bukti'));
        await tester.pumpAndSettle();

        expect(
          controller.findProofReviewByOrderId('ord-109')!.proof.status,
          ProofReviewStatus.verified,
        );
        expect(pushedRoutes, contains(RouteNames.serviceCompletion('ord-109')));
      },
    );
  });

  group('ServiceCompletionScreen (CUST-15)', () {
    testWidgets(
      'shows 23:41 escrow countdown, handles complaint mediation dialog, and confirms completion',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);
        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          buildHarness(
            tester,
            pushedRoutes: pushedRoutes,
            home: ServiceCompletionScreen(
              orderId: 'ord-109',
              serviceOrderController: controller,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.byType(CountdownTimerPill), findsOneWidget);
        expect(find.textContaining('23:41'), findsOneWidget);

        // Complaint / mediation dialog -> navigates to /complaints/disp-901
        await scrollToAndTap(tester, find.text('Laporkan Kendala / Komplain'));
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.textContaining('Mediasi'), findsWidgets);
        await tester.tap(find.text('Lanjutkan ke Mediasi'));
        await tester.pumpAndSettle();
        expect(pushedRoutes, contains(RouteNames.complaintDetail('disp-901')));
        expect(find.textContaining('disp-901'), findsWidgets);
        FloatingToast.dismiss();
        Navigator.of(
          tester.element(
            find.text('Route: ${RouteNames.complaintDetail('disp-901')}'),
          ),
        ).pop();
        await tester.pumpAndSettle();

        // Confirm completion on a fresh ord-109 state
        final confirmController = createSeededServiceOrderController();
        addTearDown(confirmController.dispose);
        await tester.pumpWidget(
          buildHarness(
            tester,
            home: ServiceCompletionScreen(
              key: const ValueKey('confirm-flow'),
              orderId: 'ord-109',
              serviceOrderController: confirmController,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));

        await scrollToAndTap(tester, find.text('Konfirmasi Pekerjaan Selesai'));
        await tester.pump(const Duration(milliseconds: 200));

        final completed = confirmController.findOrderById('ord-109')!;
        expect(completed.mainStatus, ServiceOrderMainStatus.completed);
        expect(completed.subStatus, ServiceOrderSubStatus.completedNormal);
      },
    );

    testWidgets(
      'handles cancelled ord-103 by hiding Auto-Release, hiding Menunggu Konfirmasi, and disabling complaint CTA',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(
            tester,
            home: ServiceCompletionScreen(
              orderId: 'ord-103',
              serviceOrderController: controller,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('Batal: Sparepart Kosong'), findsOneWidget);
        expect(find.textContaining('Auto-Release'), findsNothing);
        expect(find.byType(CountdownTimerPill), findsNothing);
        expect(find.text('Menunggu Konfirmasi'), findsNothing);
        expect(find.textContaining('Perlindungan Escrow'), findsNothing);

        final complaintButton = tester.widget<ServioButton>(
          find.widgetWithText(ServioButton, 'Laporkan Kendala / Komplain'),
        );
        expect(complaintButton.onPressed, isNull);

        final confirmButton = tester.widget<ServioButton>(
          find.widgetWithText(ServioButton, 'Konfirmasi Pekerjaan Selesai'),
        );
        expect(confirmButton.onPressed, isNull);
      },
    );
  });

  group('ServicePaymentScreen (CUST-15)', () {
    testWidgets(
      'selects methods, copies VA, runs simulated Cek Status Pembayaran, and updates order',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);
        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          buildHarness(
            tester,
            pushedRoutes: pushedRoutes,
            home: ServicePaymentScreen(
              paymentId: 'ord-106',
              serviceOrderController: controller,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.byType(CountdownTimerPill), findsOneWidget);
        expect(find.textContaining('30:00'), findsOneWidget);
        expect(find.text('QRIS (Semua E-Wallet & Bank)'), findsOneWidget);
        expect(find.text('BCA Virtual Account'), findsWidgets);
        expect(find.text('Mandiri Virtual Account'), findsOneWidget);
        expect(find.text('GoPay'), findsOneWidget);

        // Switch to BCA VA and copy VA
        await scrollToAndTap(tester, find.text('BCA Virtual Account').first);
        await tester.pump(const Duration(milliseconds: 100));
        await scrollToAndTap(tester, find.text('Salin VA'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.textContaining('VA disalin'), findsOneWidget);

        // Check payment status -> loading -> complete after 1200ms
        await scrollToAndTap(tester, find.text('Cek Status Pembayaran'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.textContaining('Memverifikasi'), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 1100));
        await tester.pump(const Duration(milliseconds: 200));

        final paid = controller.findOrderById('ord-106')!;
        expect(paid.isExecutionPaid, isTrue);
        expect(paid.subStatus, ServiceOrderSubStatus.priceApproved);
        expect(paid.paymentMethod, ServicePaymentMethod.bcaVa);
        expect(pushedRoutes, contains(RouteNames.orderDetail('ord-106')));
      },
    );

    testWidgets(
      'disposes safely mid-loading without pending timers or setState exceptions',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(
            tester,
            home: ServicePaymentScreen(
              paymentId: 'ord-105',
              serviceOrderController: controller,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));

        await scrollToAndTap(tester, find.text('Cek Status Pembayaran'));
        await tester.pump(const Duration(milliseconds: 200));

        // Dispose immediately while verification timer is active
        await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
        await tester.pump(const Duration(seconds: 2));

        expect(tester.takeException(), isNull);
        expect(controller.findOrderById('ord-105')!.isSurveyPaid, isFalse);
      },
    );

    testWidgets(
      'shows cancelled error badge and Pesanan Dibatalkan CTA on cancelled ord-103 without Lunas',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(
            tester,
            home: ServicePaymentScreen(
              paymentId: 'ord-103',
              serviceOrderController: controller,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('Batal: Sparepart Kosong'), findsOneWidget);
        expect(find.text('Pesanan Dibatalkan'), findsOneWidget);
        expect(find.text('Lunas'), findsNothing);
        expect(find.text('Pembayaran Sudah Selesai'), findsNothing);
        expect(find.byType(CountdownTimerPill), findsNothing);
        expect(find.text('Pilih Kanal Pembayaran'), findsNothing);

        final ctaButton = tester.widget<ServioButton>(
          find.widgetWithText(ServioButton, 'Pesanan Dibatalkan'),
        );
        expect(ctaButton.onPressed, isNull);
      },
    );
  });

  group('Zero Overflow Safety (360px + 1.3x textScaler Dark Mode)', () {
    testWidgets('all 5 Task 6 screens render cleanly without overflow', (
      tester,
    ) async {
      final controller = createSeededServiceOrderController();
      addTearDown(controller.dispose);

      final screens = <Widget>[
        LiveServiceTrackingScreen(
          orderId: 'ord-104',
          serviceOrderController: controller,
        ),
        QuotationReviewScreen(
          quotationId: 'qt-108',
          serviceOrderController: controller,
        ),
        ProofReviewScreen(
          orderId: 'ord-109',
          serviceOrderController: controller,
        ),
        ServiceCompletionScreen(
          orderId: 'ord-109',
          serviceOrderController: controller,
        ),
        ServicePaymentScreen(
          paymentId: 'ord-106',
          serviceOrderController: controller,
        ),
      ];

      for (final screen in screens) {
        await tester.pumpWidget(
          buildHarness(
            tester,
            theme: AppTheme.dark(),
            width: 360,
            height: 740,
            textScale: 1.3,
            home: screen,
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(
          tester.takeException(),
          isNull,
          reason: 'Overflow on ${screen.runtimeType}',
        );
      }
    });
  });
}
