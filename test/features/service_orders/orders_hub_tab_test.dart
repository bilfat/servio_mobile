import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fixtures/test_seeded_controllers.dart';

import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/state/cart_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/core/theme/theme_controller.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/customer_home/screens/customer_phase1_shell_screen.dart';
import 'package:servio_mobile/features/customer_home/widgets/active_order_banner.dart';
import 'package:servio_mobile/features/service_orders/controllers/service_order_controller.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/screens/orders_hub_tab.dart';
import 'package:servio_mobile/features/service_orders/widgets/order_status_tabs.dart';
import 'package:servio_mobile/features/service_orders/widgets/product_order_card.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_order_card.dart';
import 'package:servio_mobile/shared/widgets/empty_state_view.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  Widget wrapOrdersHub({
    required AppSessionController session,
    required ServiceOrderController controller,
    List<String>? pushedRoutes,
    ThemeData? theme,
    double width = 390,
    double textScale = 1.0,
    OrderHubDomain initialDomain = OrderHubDomain.service,
  }) {
    return MediaQuery(
      data: MediaQueryData(
        size: Size(width, 844),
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
        home: Scaffold(
          body: OrdersHubTab(
            session: session,
            serviceOrderController: controller,
            initialDomain: initialDomain,
          ),
        ),
      ),
    );
  }

  group('OrdersHubTab - Guest vs Authenticated', () {
    testWidgets(
      'shows Guest gate for Guest and transitions reactively to order hub after Customer login',
      (tester) async {
        final session = AppSessionController();
        final controller = createSeededServiceOrderController();
        addTearDown(() {
          session.dispose();
          controller.dispose();
        });

        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          wrapOrdersHub(
            session: session,
            controller: controller,
            pushedRoutes: pushedRoutes,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Pesanan Saya'), findsOneWidget);
        expect(find.text('Masuk / Daftar Pelanggan'), findsOneWidget);
        expect(find.byType(OrderStatusTabs), findsNothing);

        await tester.tap(find.text('Masuk / Daftar Pelanggan'));
        await tester.pumpAndSettle();
        expect(pushedRoutes, contains(RouteNames.login));

        // Return to OrdersHubTab and log in as Customer
        Navigator.of(tester.element(find.text('Route: ${RouteNames.login}'))).pop();
        await tester.pumpAndSettle();

        await session.loginDemoRole(ServioRole.customer);
        await tester.pumpAndSettle();

        expect(find.byType(OrderStatusTabs), findsOneWidget);
        expect(find.text('Garansi & Klaim'), findsOneWidget);

        await tester.tap(find.text('Garansi & Klaim'));
        await tester.pumpAndSettle();
        expect(pushedRoutes, contains(RouteNames.warranties));
      },
    );
  });

  group('OrdersHubTab - Pesanan Jasa 6 Tabs & Penilaian Subfilter', () {
    testWidgets(
      'filters across all 6 Jasa tabs, Penilaian subfilters, quick CTAs, and EmptyStateView',
      (tester) async {
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final controller = createSeededServiceOrderController();
        addTearDown(() {
          session.dispose();
          controller.dispose();
        });

        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          wrapOrdersHub(
            session: session,
            controller: controller,
            pushedRoutes: pushedRoutes,
          ),
        );
        await tester.pumpAndSettle();

        // Domain switcher counts
        expect(find.text('Pesanan Jasa'), findsOneWidget);
        expect(find.text('Pesanan Barang'), findsOneWidget);

        // Verify all 6 Jasa tab labels exist
        for (final label in const [
          'Belum Bayar',
          'Menunggu Jadwal',
          'Berlangsung',
          'Selesai',
          'Batal',
          'Penilaian',
        ]) {
          expect(find.text(label), findsOneWidget);
        }

        // 1. Belum Bayar (#SRV-2026-105, #SRV-2026-106)
        expect(find.text('#SRV-2026-105'), findsOneWidget);
        expect(find.text('#SRV-2026-106'), findsOneWidget);
        expect(find.byType(ServiceOrderCard), findsNWidgets(2));

        // Tap Bayar Sekarang CTA -> /payments/ord-105
        await tester.tap(find.text('Bayar Sekarang').first);
        await tester.pumpAndSettle();
        expect(pushedRoutes.last, RouteNames.servicePayment('ord-105'));
        Navigator.of(
          tester.element(find.text('Route: ${RouteNames.servicePayment('ord-105')}')),
        ).pop();
        await tester.pumpAndSettle();

        // 2. Menunggu Jadwal (#SRV-2026-107)
        await tester.tap(find.text('Menunggu Jadwal'));
        await tester.pumpAndSettle();
        expect(find.text('#SRV-2026-107'), findsOneWidget);

        // 3. Berlangsung (#SRV-2026-104, #SRV-2026-108, #SRV-2026-109)
        await tester.tap(find.text('Berlangsung'));
        await tester.pumpAndSettle();
        expect(find.text('#SRV-2026-104'), findsOneWidget);
        expect(find.text('#SRV-2026-108'), findsOneWidget);
        expect(find.text('Lacak Teknisi'), findsOneWidget);
        expect(find.text('Tinjau Diagnosa'), findsOneWidget);

        // Tap Lacak Teknisi -> /tracking/service/ord-104
        await tester.tap(find.text('Lacak Teknisi'));
        await tester.pumpAndSettle();
        expect(pushedRoutes.last, RouteNames.trackingService('ord-104'));
        Navigator.of(
          tester.element(
            find.text('Route: ${RouteNames.trackingService('ord-104')}'),
          ),
        ).pop();
        await tester.pumpAndSettle();

        // 4. Selesai (#SRV-2026-102, #SRV-2026-101)
        await tester.tap(find.text('Selesai'));
        await tester.pumpAndSettle();
        expect(find.text('#SRV-2026-102'), findsOneWidget);
        final verticalJasaScroll = find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .last;
        await tester.scrollUntilVisible(
          find.text('#SRV-2026-101'),
          180,
          scrollable: verticalJasaScroll,
        );
        await tester.pumpAndSettle();
        expect(find.text('#SRV-2026-101'), findsOneWidget);

        // 5. Batal (#SRV-2026-103)
        final batalTab = find.text('Batal');
        await tester.ensureVisible(batalTab);
        await tester.tap(batalTab);
        await tester.pumpAndSettle();
        expect(find.text('#SRV-2026-103'), findsOneWidget);

        // 6. Penilaian + Subfilters (Semua | Belum Diulas | Sudah Diulas)
        final penilaianTab = find.text('Penilaian');
        await tester.ensureVisible(penilaianTab);
        await tester.tap(penilaianTab);
        await tester.pumpAndSettle();

        expect(find.text('Semua'), findsOneWidget);
        expect(find.text('Belum Diulas'), findsOneWidget);
        expect(find.text('Sudah Diulas'), findsOneWidget);
        expect(find.text('#SRV-2026-102'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('#SRV-2026-101'),
          180,
          scrollable: verticalJasaScroll,
        );
        await tester.pumpAndSettle();
        expect(find.text('#SRV-2026-101'), findsOneWidget);

        await tester.tap(find.text('Belum Diulas'));
        await tester.pumpAndSettle();
        expect(find.text('#SRV-2026-102'), findsOneWidget);
        expect(find.text('#SRV-2026-101'), findsNothing);

        await tester.tap(find.text('Sudah Diulas'));
        await tester.pumpAndSettle();
        expect(find.text('#SRV-2026-101'), findsOneWidget);
        expect(find.text('#SRV-2026-102'), findsNothing);

        // Cancel #SRV-2026-107 -> Menunggu Jadwal shows EmptyStateView
        controller.cancelOrder('ord-107', reason: 'Ganti tanggal');
        final scheduleTab = find.text('Menunggu Jadwal');
        await tester.ensureVisible(scheduleTab);
        await tester.tap(scheduleTab);
        await tester.pumpAndSettle();
        expect(find.byType(EmptyStateView), findsOneWidget);
      },
    );
  });

  group('OrdersHubTab - Pesanan Barang 7 Tabs & Penilaian Subfilter', () {
    testWidgets(
      'switches to Pesanan Barang, verifies all 7 tabs and Penilaian subfilters',
      (tester) async {
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final controller = createSeededServiceOrderController();
        addTearDown(() {
          session.dispose();
          controller.dispose();
        });

        await tester.pumpWidget(
          wrapOrdersHub(session: session, controller: controller),
        );
        await tester.pumpAndSettle();

        // Switch domain to Pesanan Barang
        await tester.tap(find.text('Pesanan Barang'));
        await tester.pumpAndSettle();

        for (final label in const [
          'Belum Bayar',
          'Diproses',
          'Dikirim',
          'Tiba',
          'Selesai',
          'Batal',
          'Penilaian',
        ]) {
          expect(
            find.descendant(
              of: find.byType(OrderStatusTabs),
              matching: find.text(label),
            ),
            findsOneWidget,
          );
        }

        // Belum Bayar -> #PRD-2026-201
        expect(find.byType(ProductOrderCard), findsOneWidget);
        expect(find.text('#PRD-2026-201'), findsOneWidget);
        expect(find.text('Bayar Sekarang'), findsOneWidget);

        // Diproses -> #PRD-2026-202
        await tester.tap(find.text('Diproses'));
        await tester.pumpAndSettle();
        expect(find.text('#PRD-2026-202'), findsOneWidget);

        // Dikirim -> #PRD-2026-203
        await tester.tap(find.text('Dikirim'));
        await tester.pumpAndSettle();
        expect(find.text('#PRD-2026-203'), findsOneWidget);
        expect(find.text('Lacak Paket'), findsOneWidget);

        // Tiba -> #PRD-2026-204
        final tibaTab = find.descendant(
          of: find.byType(OrderStatusTabs),
          matching: find.text('Tiba'),
        );
        await tester.ensureVisible(tibaTab);
        await tester.tap(tibaTab);
        await tester.pumpAndSettle();
        expect(find.text('#PRD-2026-204'), findsOneWidget);
        expect(find.text('Konfirmasi Terima'), findsOneWidget);

        // Selesai -> #PRD-2026-205
        final selesaiTab = find.descendant(
          of: find.byType(OrderStatusTabs),
          matching: find.text('Selesai'),
        );
        await tester.ensureVisible(selesaiTab);
        await tester.tap(selesaiTab);
        await tester.pumpAndSettle();
        expect(find.text('#PRD-2026-205'), findsOneWidget);

        // Batal -> #PRD-2026-206
        final batalTab = find.descendant(
          of: find.byType(OrderStatusTabs),
          matching: find.text('Batal'),
        );
        await tester.ensureVisible(batalTab);
        await tester.tap(batalTab);
        await tester.pumpAndSettle();
        expect(find.text('#PRD-2026-206'), findsOneWidget);

        // Penilaian -> #PRD-2026-207 (unreviewed) + #PRD-2026-205 (reviewed)
        final penilaianTab = find.descendant(
          of: find.byType(OrderStatusTabs),
          matching: find.text('Penilaian'),
        );
        await tester.ensureVisible(penilaianTab);
        await tester.tap(penilaianTab);
        await tester.pumpAndSettle();

        final verticalProductScroll = find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .last;
        await tester.scrollUntilVisible(
          find.text('#PRD-2026-205'),
          180,
          scrollable: verticalProductScroll,
        );
        await tester.pumpAndSettle();
        expect(find.text('#PRD-2026-205'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('#PRD-2026-207'),
          180,
          scrollable: verticalProductScroll,
        );
        await tester.pumpAndSettle();
        expect(find.text('#PRD-2026-207'), findsOneWidget);

        await tester.tap(find.text('Belum Diulas'));
        await tester.pumpAndSettle();
        expect(find.text('#PRD-2026-207'), findsOneWidget);
        expect(find.text('#PRD-2026-205'), findsNothing);

        await tester.tap(find.text('Sudah Diulas'));
        await tester.pumpAndSettle();
        expect(find.text('#PRD-2026-205'), findsOneWidget);
        expect(find.text('#PRD-2026-207'), findsNothing);
      },
    );
  });

  group('CustomerPhase1ShellScreen Live Banner, Profil Orders & Dark 360px 1.3x', () {
    testWidgets(
      'updates ActiveOrderBanner and Profil -> Pesanan Saya OrdersHubTab reactively on ServiceOrderController mutations',
      (tester) async {
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final themeController = ThemeController();
        final locationController = createSeededLocationController();
        final cartController = CartController();
        final orderController = createSeededServiceOrderController();
        addTearDown(() {
          session.dispose();
          themeController.dispose();
          locationController.dispose();
          cartController.dispose();
          orderController.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            onGenerateRoute: (settings) {
              if (settings.name == RouteNames.customerOrders) {
                return MaterialPageRoute<void>(
                  settings: settings,
                  builder: (_) => OrdersHubTab(
                    session: session,
                    serviceOrderController: orderController,
                    showScaffoldAppBar: true,
                  ),
                );
              }
              return null;
            },
            home: CustomerPhase1ShellScreen(
              session: session,
              themeController: themeController,
              locationController: locationController,
              cartController: cartController,
              serviceOrderController: orderController,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // ActiveOrderBanner displays live #SRV-2026-104 workerOtw
        expect(find.byType(ActiveOrderBanner), findsOneWidget);
        expect(find.text('#SRV-2026-104'), findsOneWidget);

        // Cancel ord-104 -> banner promotes #SRV-2026-108
        orderController.cancelOrder('ord-104', reason: 'Jadwal ulang');
        await tester.pumpAndSettle();
        expect(find.text('#SRV-2026-108'), findsOneWidget);

        // Create new booking -> Profil -> Lihat Semua opens OrdersHubTab with new order
        orderController.createBooking(
          serviceId: 'srv-cuci-ac',
          serviceTitle: 'Cuci AC Split Kamar Tamu',
          providerId: 'prv-sejuk-jaya',
          providerName: 'Sejuk Jaya Teknik',
          brand: 'Sharp 1 PK',
          issueDetails: 'Cuci AC rutin berkala.',
          addressStreet: 'Jl. Kemang No. 8',
          cityCode: 'JKT-SELATAN',
          cityLabel: 'Jakarta Selatan',
          scheduleMode: 'NANTI',
          scheduledDateLabel: 'Besok',
          scheduledTimeLabel: '10:00 WIB',
          surveyFee: 0,
          paymentMethod: ServicePaymentMethod.qris,
          markSurveyPaid: true,
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Profil'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Lihat Semua'),
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Lihat Semua'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lihat Semua'));
        await tester.pumpAndSettle();
        expect(find.byType(OrdersHubTab), findsOneWidget);

        await tester.tap(find.text('Menunggu Jadwal'));
        await tester.pumpAndSettle();
        expect(find.text('Cuci AC Split Kamar Tamu'), findsOneWidget);
      },
    );

    testWidgets(
      'renders OrdersHubTab from Profil -> Lihat Semua at 360px + 1.3x Dark Mode with zero overflow across Jasa & Barang',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final themeController = ThemeController();
        final locationController = createSeededLocationController();
        final cartController = CartController();
        final orderController = createSeededServiceOrderController();
        addTearDown(() {
          session.dispose();
          themeController.dispose();
          locationController.dispose();
          cartController.dispose();
          orderController.dispose();
        });

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 740),
              textScaler: TextScaler.linear(1.3),
            ),
            child: MaterialApp(
              theme: AppTheme.dark(),
              onGenerateRoute: (settings) {
                if (settings.name == RouteNames.customerOrders) {
                  return MaterialPageRoute<void>(
                    settings: settings,
                    builder: (_) => OrdersHubTab(
                      session: session,
                      serviceOrderController: orderController,
                      showScaffoldAppBar: true,
                    ),
                  );
                }
                return null;
              },
              home: CustomerPhase1ShellScreen(
                session: session,
                themeController: themeController,
                locationController: locationController,
                cartController: cartController,
                serviceOrderController: orderController,
                initialTabIndex: 4,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.scrollUntilVisible(
          find.text('Lihat Semua'),
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Lihat Semua'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lihat Semua'));
        await tester.pumpAndSettle();
        expect(find.byType(OrdersHubTab), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Tap Penilaian in Jasa domain
        final penilaianJasa = find.text('Penilaian');
        await tester.ensureVisible(penilaianJasa);
        await tester.tap(penilaianJasa);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Switch to Pesanan Barang & open Penilaian
        await tester.tap(find.text('Pesanan Barang'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final penilaianBarang = find.text('Penilaian');
        await tester.ensureVisible(penilaianBarang);
        await tester.tap(penilaianBarang);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
