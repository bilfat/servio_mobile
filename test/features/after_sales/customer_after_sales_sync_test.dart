import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/core/theme/theme_controller.dart';
import 'package:servio_mobile/features/account/controllers/account_hub_controller.dart';
import 'package:servio_mobile/features/account/screens/customer_account_hub_tab.dart';
import 'package:servio_mobile/features/account/screens/support_hub_screen.dart';
import 'package:servio_mobile/features/account/widgets/customer_footer_trust_card.dart';
import 'package:servio_mobile/features/after_sales/controllers/after_sales_controller.dart';
import 'package:servio_mobile/features/after_sales/models/after_sales_models.dart';
import 'package:servio_mobile/features/after_sales/screens/return_detail_screen.dart';
import 'package:servio_mobile/features/after_sales/screens/warranties_hub_screen.dart';
import 'package:servio_mobile/features/after_sales/screens/warranty_detail_screen.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/product_orders/controllers/product_order_controller.dart';
import 'package:servio_mobile/features/product_orders/screens/product_order_detail_screen.dart';
import 'package:servio_mobile/features/product_orders/widgets/product_order_actions_section.dart';
import 'package:servio_mobile/features/product_orders/widgets/product_order_after_sales_sheets.dart';
import 'package:servio_mobile/features/product_orders/widgets/product_return_sheet.dart';
import 'package:servio_mobile/features/service_orders/controllers/service_order_controller.dart';
import 'package:servio_mobile/features/service_orders/screens/orders_hub_tab.dart';
import 'package:servio_mobile/features/service_orders/screens/service_completion_screen.dart';
import 'package:servio_mobile/features/service_orders/screens/service_order_detail_screen.dart';
import 'package:servio_mobile/features/service_orders/widgets/order_review_warranty_sheets.dart';
import 'package:servio_mobile/features/service_orders/widgets/order_status_tabs.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_order_sticky_bar.dart';
import 'package:servio_mobile/features/spay/controllers/spay_wallet_controller.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _buildHarness(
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
      key: UniqueKey(),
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

Future<void> _scrollToAndTap(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
}

Future<void> _tapInSheet(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    150,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.ensureVisible(finder);
  await tester.pump(const Duration(milliseconds: 100));
  await tester.tap(finder);
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(FloatingToast.dismiss);

  group('Phase 7 Task 1: After-Sales State Unification', () {
    testWidgets(
      'ProductOrderDetailScreen return submission syncs to AfterSalesController, WarrantiesHubScreen & ReturnDetailScreen',
      (tester) async {
        final spay = SPayWalletController();
        final afterSales = AfterSalesController(spayWalletController: spay);
        final productCtrl = ProductOrderController(
          spayWalletController: spay,
          afterSalesController: afterSales,
        );
        addTearDown(() {
          productCtrl.dispose();
          afterSales.dispose();
          spay.dispose();
        });

        await tester.pumpWidget(
          _buildHarness(
            tester,
            home: ProductOrderDetailScreen(
              orderId: 'prd-ord-204',
              productOrderController: productCtrl,
              afterSalesController: afterSales,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await _scrollToAndTap(tester, find.text('Ajukan Retur Barang'));
        await tester.pumpAndSettle();
        expect(find.byType(ProductReturnModal), findsOneWidget);

        await tester.enterText(
          find.byType(TextFormField).last,
          'Segel tutup galon oli rembes saat diterima kurir.',
        );
        await _tapInSheet(tester, find.text('Kirim Pengajuan Retur'));
        await tester.pumpAndSettle();
        FloatingToast.dismiss();

        final updatedOrder = productCtrl.findOrderById('prd-ord-204')!;
        expect(updatedOrder.returnRecord, isNotNull);
        final returnId = updatedOrder.returnRecord!.id;

        // Verify synced into AfterSalesController
        expect(afterSales.findReturnById(returnId), isNotNull);
        expect(
          afterSales.activeSubmissions.any((c) => c.orderId == 'prd-ord-204'),
          isTrue,
        );

        // Verify appears in WarrantiesHubScreen Tab 2 (Sedang Diajukan)
        await tester.pumpWidget(
          _buildHarness(
            tester,
            home: WarrantiesHubScreen(
              controller: afterSales,
              initialTab: 1,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Oli Mesin Full Synthetic'),
          findsWidgets,
        );
        expect(find.text('Detail Pengembalian'), findsWidgets);

        // Verify ReturnDetailScreen resolves the newly created returnId
        await tester.pumpWidget(
          _buildHarness(
            tester,
            home: ReturnDetailScreen(
              returnId: returnId,
              controller: afterSales,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('#PRD-2026-204'), findsWidgets);
        expect(find.text('Salin Alamat'), findsOneWidget);
      },
    );

    testWidgets(
      'ProductOrderDetailScreen warranty claim submission syncs to AfterSalesController & WarrantiesHubScreen',
      (tester) async {
        final afterSales = AfterSalesController();
        final productCtrl = ProductOrderController(
          afterSalesController: afterSales,
        );
        addTearDown(() {
          productCtrl.dispose();
          afterSales.dispose();
        });

        await tester.pumpWidget(
          _buildHarness(
            tester,
            home: ProductOrderDetailScreen(
              orderId: 'prd-ord-207',
              productOrderController: productCtrl,
              afterSalesController: afterSales,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await _scrollToAndTap(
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
          'Pompa ban digital mati mendadak saat pemakaian pertama.',
        );
        await _tapInSheet(
          tester,
          find.descendant(
            of: find.byType(WarrantyClaimModal),
            matching: find.text('Ajukan Klaim Garansi'),
          ),
        );
        await tester.pumpAndSettle();
        FloatingToast.dismiss();

        final updatedOrder = productCtrl.findOrderById('prd-ord-207')!;
        expect(updatedOrder.warrantyClaimId, isNotNull);
        final resolved = afterSales.resolveWarrantyOrCase(
          updatedOrder.warrantyClaimId!,
        );
        expect(resolved.claimCase, isNotNull);
        expect(resolved.claimCase!.orderId, 'prd-ord-207');
      },
    );

    testWidgets(
      'WarrantyClaimQuickSheet on ServiceOrderDetailScreen persists claim in AfterSalesController',
      (tester) async {
        final serviceCtrl = ServiceOrderController();
        final afterSales = AfterSalesController();
        addTearDown(() {
          serviceCtrl.dispose();
          afterSales.dispose();
        });

        await tester.pumpWidget(
          _buildHarness(
            tester,
            home: ServiceOrderDetailScreen(
              orderId: 'ord-102',
              serviceOrderController: serviceCtrl,
              afterSalesController: afterSales,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.descendant(
            of: find.byType(ServiceOrderStickyBar),
            matching: find.text('Ajukan Klaim Garansi'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(WarrantyClaimQuickSheet), findsOneWidget);

        await tester.enterText(
          find.byType(TextFormField).first,
          'Pipa pembuangan wastafel kembali merembes setelah 3 hari.',
        );
        await tester.tap(
          find.descendant(
            of: find.byType(WarrantyClaimQuickSheet),
            matching: find.text('Ajukan Klaim Garansi'),
          ),
        );
        await tester.pumpAndSettle();
        FloatingToast.dismiss();

        final createdCase = afterSales.cases.firstWhere(
          (c) => c.id == 'wrm-srv-ord-102',
        );
        expect(createdCase.category, AfterSalesCategory.service);
        expect(
          createdCase.description,
          'Pipa pembuangan wastafel kembali merembes setelah 3 hari.',
        );
      },
    );
  });

  group('Phase 7 Task 1: All 4 Dead Routes Wired to Active UI CTAs', () {
    testWidgets(
      'WarrantiesHubScreen & WarrantyDetailScreen push /returns/new, /returns/:id & /complaints/:id',
      (tester) async {
        final afterSales = AfterSalesController();
        addTearDown(afterSales.dispose);
        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          _buildHarness(
            tester,
            pushedRoutes: pushedRoutes,
            home: WarrantiesHubScreen(
              controller: afterSales,
              initialTab: 1,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. /returns/new CTA on WarrantiesHubScreen
        await _scrollToAndTap(tester, find.text('Cek Kelayakan Retur'));
        await tester.pumpAndSettle();
        expect(pushedRoutes, contains(RouteNames.returnsNew));
        await tester.pageBack();
        await tester.pumpAndSettle();

        // 2. /returns/:id CTA on submission card (case-wrm-02 -> ret-201)
        await _scrollToAndTap(tester, find.text('Detail Pengembalian'));
        await tester.pumpAndSettle();
        expect(pushedRoutes, contains(RouteNames.returnDetail('ret-201')));
        await tester.pageBack();
        await tester.pumpAndSettle();

        // 3. WarrantyDetailScreen pushes /returns/:id and /complaints/:id
        await tester.pumpWidget(
          _buildHarness(
            tester,
            pushedRoutes: pushedRoutes,
            home: WarrantyDetailScreen(
              warrantyId: 'case-wrm-02',
              controller: afterSales,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await _scrollToAndTap(tester, find.text('Pantau Retur'));
        await tester.pumpAndSettle();
        expect(pushedRoutes.last, RouteNames.returnDetail('ret-201'));
        await tester.pageBack();
        await tester.pumpAndSettle();

        await _scrollToAndTap(tester, find.text('Pusat Mediasi & Sengketa'));
        await tester.pumpAndSettle();
        expect(pushedRoutes.last, RouteNames.complaintDetail('disp-901'));
      },
    );

    testWidgets(
      'ProductOrderDetailScreen pushes /returns/new, /returns/:id, /complaints/:id & /reviews/:id',
      (tester) async {
        final afterSales = AfterSalesController();
        final productCtrl = ProductOrderController(
          afterSalesController: afterSales,
        );
        addTearDown(() {
          productCtrl.dispose();
          afterSales.dispose();
        });
        productCtrl.submitProductReturn(
          'prd-ord-207',
          itemProductIds: const ['prd-pompa-ban'],
          returnQuantity: 1,
          chosenSolution: 'REFUND',
          reason: 'Barang cacat',
          description: 'Kompresor pompa tidak mengeluarkan tekanan udara.',
        );
        final returnId = productCtrl.findOrderById('prd-ord-207')!.returnRecord!.id;
        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          _buildHarness(
            tester,
            pushedRoutes: pushedRoutes,
            home: ProductOrderDetailScreen(
              orderId: 'prd-ord-207',
              productOrderController: productCtrl,
              afterSalesController: afterSales,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await _scrollToAndTap(tester, find.text('Halaman Ulasan Lengkap'));
        await tester.pumpAndSettle();
        expect(pushedRoutes.last, RouteNames.orderReview('prd-ord-207'));
        await tester.pageBack();
        await tester.pumpAndSettle();

        await _scrollToAndTap(tester, find.text('Pantau Retur'));
        await tester.pumpAndSettle();
        expect(pushedRoutes.last, RouteNames.returnDetail(returnId));
        await tester.pageBack();
        await tester.pumpAndSettle();

        await _scrollToAndTap(tester, find.text('Buka Kasus Mediasi'));
        await tester.pumpAndSettle();
        expect(pushedRoutes.last, RouteNames.complaintDetail('disp-901'));
        await tester.pageBack();
        await tester.pumpAndSettle();

        await _scrollToAndTap(
          tester,
          find.text('Cek Kelayakan Retur / Garansi'),
        );
        await tester.pumpAndSettle();
        expect(pushedRoutes.last, '${RouteNames.returnsNew}?orderId=prd-ord-207');
      },
    );

    testWidgets(
      'ServiceCompletionScreen, ServiceOrderDetailScreen, SupportHubScreen & OrdersHubTab push /complaints/:id and /reviews/:id',
      (tester) async {
        final serviceCtrl = ServiceOrderController();
        final afterSales = AfterSalesController();
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        addTearDown(() {
          serviceCtrl.dispose();
          afterSales.dispose();
          session.dispose();
        });
        final pushedRoutes = <String>[];

        // ServiceCompletionScreen dispute -> /complaints/disp-901
        await tester.pumpWidget(
          _buildHarness(
            tester,
            pushedRoutes: pushedRoutes,
            home: ServiceCompletionScreen(
              orderId: 'ord-109',
              serviceOrderController: serviceCtrl,
              afterSalesController: afterSales,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        await _scrollToAndTap(tester, find.text('Laporkan Kendala / Komplain'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lanjutkan ke Mediasi'));
        await tester.pumpAndSettle();
        expect(pushedRoutes, contains(RouteNames.complaintDetail('disp-901')));
        FloatingToast.dismiss();

        // ServiceOrderDetailScreen completed -> Ulasan Lengkap -> /reviews/ord-102
        await tester.pumpWidget(
          _buildHarness(
            tester,
            pushedRoutes: pushedRoutes,
            home: ServiceOrderDetailScreen(
              orderId: 'ord-102',
              serviceOrderController: serviceCtrl,
              afterSalesController: afterSales,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await _scrollToAndTap(tester, find.text('Lihat Halaman Ulasan Lengkap'));
        await tester.pumpAndSettle();
        expect(pushedRoutes.last, RouteNames.orderReview('ord-102'));

        // SupportHubScreen -> Pusat Mediasi & Sengketa -> /complaints/disp-901
        await tester.pumpWidget(
          _buildHarness(
            tester,
            pushedRoutes: pushedRoutes,
            home: const SupportHubScreen(),
          ),
        );
        await tester.pumpAndSettle();
        await _scrollToAndTap(tester, find.text('Pusat Mediasi & Sengketa'));
        await tester.pumpAndSettle();
        expect(pushedRoutes.last, RouteNames.complaintDetail('disp-901'));

        // OrdersHubTab Penilaian cards -> /reviews/:id
        await tester.pumpWidget(
          _buildHarness(
            tester,
            pushedRoutes: pushedRoutes,
            home: Scaffold(
              body: OrdersHubTab(
                session: session,
                serviceOrderController: serviceCtrl,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final penilaianTab = find.descendant(
          of: find.byType(OrderStatusTabs),
          matching: find.text('Penilaian'),
        );
        await tester.ensureVisible(penilaianTab);
        await tester.tap(penilaianTab);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Beri Ulasan').first);
        await tester.pumpAndSettle();
        expect(pushedRoutes.last, RouteNames.orderReview('ord-102'));
      },
    );
  });

  group('Phase 7 Task 1: CustomerFooterTrustCard & 360px + 1.3x Dark Mode', () {
    testWidgets(
      'renders 4 trust pillars, KBLI 2026 notice, opens legal policy sheets, and passes 360px + 1.3x Dark Mode overflow safety',
      (tester) async {
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final theme = ThemeController();
        final account = AccountHubController();
        addTearDown(() {
          session.dispose();
          theme.dispose();
          account.dispose();
        });

        await tester.pumpWidget(
          _buildHarness(
            tester,
            width: 360,
            height: 780,
            textScale: 1.3,
            theme: AppTheme.dark(),
            home: Scaffold(
              body: CustomerAccountHubTab(
                session: session,
                themeController: theme,
                accountController: account,
                onLogin: () {},
                onRegister: () {},
                onLogout: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.scrollUntilVisible(
          find.byType(CustomerFooterTrustCard),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        expect(find.text('Escrow Dana Aman'), findsOneWidget);
        expect(find.text('Garansi 30–90 Hari'), findsOneWidget);
        expect(find.text('Teknisi & Toko Terverifikasi'), findsOneWidget);
        expect(find.text('Mediasi Sengketa Adil'), findsOneWidget);
        expect(find.textContaining('KBLI 2026'), findsOneWidget);

        // Open Syarat & Ketentuan bottom sheet
        await _scrollToAndTap(tester, find.text('Syarat & Ketentuan'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.textContaining('PT Servio Teknologi Indonesia'), findsWidgets);
        await tester.tap(find.text('Tutup'));
        await tester.pumpAndSettle();
      },
    );
  });
}
