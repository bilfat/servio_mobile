import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/router/app_router.dart';
import 'package:servio_mobile/core/router/route_guards.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  group('RouteNames', () {
    test('showsBottomBar matches Customer shell routes only (Worker uses Sidebar Drawer)', () {
      expect(RouteNames.showsBottomBar(RouteNames.customerHome), isTrue);
      expect(RouteNames.showsBottomBar(RouteNames.smartDiscovery), isTrue);
      expect(RouteNames.showsBottomBar(RouteNames.workerDashboard), isFalse);
      expect(RouteNames.showsBottomBar(RouteNames.workerProfile), isFalse);

      expect(RouteNames.showsBottomBar(RouteNames.splash), isFalse);
      expect(RouteNames.showsBottomBar(RouteNames.onboarding), isFalse);
      expect(RouteNames.showsBottomBar(RouteNames.login), isFalse);
      expect(RouteNames.showsBottomBar(RouteNames.register), isFalse);
      expect(RouteNames.showsBottomBar(RouteNames.workerInvitation), isFalse);
      expect(RouteNames.showsBottomBar(RouteNames.workerGuide), isFalse);
      expect(
        RouteNames.showsBottomBar(RouteNames.categoryDetail('cat-repair')),
        isFalse,
      );
      expect(
        RouteNames.showsBottomBar(RouteNames.serviceDetail('srv-1')),
        isFalse,
      );
      expect(
        RouteNames.showsBottomBar(RouteNames.productDetail('prd-1')),
        isFalse,
      );
      expect(
        RouteNames.showsBottomBar(RouteNames.providerStorefront('prv-1')),
        isFalse,
      );
      expect(
        RouteNames.showsBottomBar(RouteNames.merchantStorefront('mrc-1')),
        isFalse,
      );
    });

    test('builds dynamic discovery and query helper routes', () {
      expect(RouteNames.categoryDetail('cat-ac'), '/categories/cat-ac');
      expect(RouteNames.serviceDetail('srv-1'), '/services/srv-1');
      expect(RouteNames.productDetail('prd-1'), '/products/prd-1');
      expect(RouteNames.providerStorefront('prv-1'), '/providers/prv-1');
      expect(RouteNames.merchantStorefront('mrc-1'), '/merchants/mrc-1');
      expect(
        RouteNames.searchWith(query: 'ac dingin', category: 'repair'),
        '/search?q=ac+dingin&category=repair',
      );
      expect(RouteNames.searchWith(), RouteNames.search);
      expect(
        RouteNames.productsByMerchant('mrc-1'),
        '/products?merchantId=mrc-1',
      );
      expect(
        RouteNames.productPayment('chk-201'),
        '/payments/products/chk-201',
      );
      expect(
        RouteNames.productOrderDetail('prd-ord-201'),
        '/orders/products/prd-ord-201',
      );
      expect(
        RouteNames.shipmentTracking('shp-203'),
        '/tracking/shipment/shp-203',
      );
      expect(
        RouteNames.checkoutProductsWith(items: 'prd-1:var-a,prd-2:var-b'),
        '/checkout/products?items=prd-1%3Avar-a%2Cprd-2%3Avar-b',
      );
      expect(RouteNames.checkoutProductsWith(), RouteNames.checkoutProducts);
      expect(
        RouteNames.checkoutProductsWith(items: '   '),
        RouteNames.checkoutProducts,
      );
    });

    test('showsBottomBar returns false for all Phase 4 focused routes', () {
      expect(RouteNames.showsBottomBar(RouteNames.cart), isFalse);
      expect(RouteNames.showsBottomBar(RouteNames.checkoutProducts), isFalse);
      expect(
        RouteNames.showsBottomBar(
          RouteNames.checkoutProductsWith(items: 'prd-1:var-a'),
        ),
        isFalse,
      );
      expect(
        RouteNames.showsBottomBar(RouteNames.productPayment('chk-201')),
        isFalse,
      );
      expect(
        RouteNames.showsBottomBar(RouteNames.productOrderDetail('prd-ord-201')),
        isFalse,
      );
      expect(
        RouteNames.showsBottomBar(RouteNames.shipmentTracking('shp-203')),
        isFalse,
      );
      expect(RouteNames.showsBottomBar(RouteNames.spay), isFalse);
    });
  });

  group('RouteGuards', () {
    test('resolveInitialRoute routes based on session role and onboarding state', () async {
      final session = AppSessionController();
      await session.loadInitialState();

      expect(RouteGuards.resolveInitialRoute(session), RouteNames.onboarding);

      await session.markOnboardingSeen();
      expect(RouteGuards.resolveInitialRoute(session), RouteNames.login);

      await session.loginDemoRole(ServioRole.customer);
      expect(RouteGuards.resolveInitialRoute(session), RouteNames.customerHome);

      await session.loginDemoRole(ServioRole.worker);
      expect(
        RouteGuards.resolveInitialRoute(session),
        RouteNames.workerDashboard,
      );
    });

    test('resolveAuthenticatedHome honors valid returnUrl per role', () {
      expect(
        RouteGuards.resolveAuthenticatedHome(
          ServioRole.customer,
          returnUrl: RouteNames.bookingsNew,
        ),
        RouteNames.bookingsNew,
      );
      expect(
        RouteGuards.resolveAuthenticatedHome(
          ServioRole.customer,
          returnUrl: RouteNames.workerDashboard,
        ),
        RouteNames.customerHome,
      );
      expect(
        RouteGuards.resolveAuthenticatedHome(
          ServioRole.worker,
          returnUrl: RouteNames.workerJobs,
        ),
        RouteNames.workerJobs,
      );
      expect(
        RouteGuards.resolveAuthenticatedHome(
          ServioRole.worker,
          returnUrl: RouteNames.bookingsNew,
        ),
        RouteNames.workerDashboard,
      );
    });

    test('resolveRedirect enforces guest, customer, and worker boundaries', () {
      expect(
        RouteGuards.resolveRedirect(
          targetRoute: RouteNames.customerHome,
          role: ServioRole.guest,
        ),
        isNull,
      );
      expect(
        RouteGuards.resolveRedirect(
          targetRoute: RouteNames.workerDashboard,
          role: ServioRole.guest,
        ),
        RouteNames.login,
      );
      expect(
        RouteGuards.resolveRedirect(
          targetRoute: RouteNames.spay,
          role: ServioRole.guest,
        ),
        RouteNames.login,
      );
      expect(
        RouteGuards.resolveRedirect(
          targetRoute: RouteNames.workerDashboard,
          role: ServioRole.customer,
        ),
        RouteNames.customerHome,
      );
      expect(
        RouteGuards.resolveRedirect(
          targetRoute: RouteNames.customerHome,
          role: ServioRole.worker,
        ),
        RouteNames.workerDashboard,
      );
      expect(
        RouteGuards.resolveRedirect(
          targetRoute: RouteNames.serviceDetail('srv-1'),
          role: ServioRole.guest,
        ),
        isNull,
      );
      expect(
        RouteGuards.resolveRedirect(
          targetRoute: RouteNames.productDetail('prd-1'),
          role: ServioRole.guest,
        ),
        isNull,
      );
      expect(
        RouteGuards.resolveRedirect(
          targetRoute: RouteNames.categoryDetail('cat-repair'),
          role: ServioRole.guest,
        ),
        isNull,
      );
      expect(
        RouteGuards.resolveRedirect(
          targetRoute: RouteNames.providerStorefront('prv-1'),
          role: ServioRole.guest,
        ),
        isNull,
      );
      expect(
        RouteGuards.resolveRedirect(
          targetRoute: RouteNames.merchantStorefront('mrc-1'),
          role: ServioRole.guest,
        ),
        isNull,
      );
    });

    test('protects Phase 3 booking, order, tracking, quotation, proof, completion & payment routes from guest', () {
      expect(RouteNames.bookings, '/bookings');
      expect(RouteNames.bookingDetail('ord-1'), '/bookings/ord-1');
      expect(RouteNames.orderDetail('ord-1'), '/orders/ord-1');
      expect(RouteNames.trackingService('ord-1'), '/tracking/service/ord-1');
      expect(RouteNames.quotationDetail('qt-1'), '/quotations/qt-1');
      expect(RouteNames.proofReview('ord-1'), '/proof/ord-1');
      expect(RouteNames.serviceCompletion('ord-1'), '/completion/ord-1');
      expect(RouteNames.servicePayment('pay-1'), '/payments/pay-1');

      expect(
        RouteNames.bookingsNewWith(
          serviceId: 'srv-cuci-ac',
          providerId: 'prv-sejuk-jaya',
          cityCode: 'JKT-SELATAN',
          rebookOrderId: 'ord-100',
        ),
        '/bookings/new?serviceId=srv-cuci-ac&providerId=prv-sejuk-jaya&cityCode=JKT-SELATAN&rebookOrderId=ord-100',
      );
      expect(RouteNames.bookingsNewWith(), RouteNames.bookingsNew);

      expect(RouteNames.showsBottomBar(RouteNames.customerOrders), isFalse);
      expect(RouteNames.showsBottomBar(RouteNames.notifications), isFalse);
      expect(RouteNames.showsBottomBar(RouteNames.bookings), isFalse);
      expect(
        RouteNames.showsBottomBar(RouteNames.bookingDetail('ord-1')),
        isFalse,
      );
      expect(
        RouteNames.showsBottomBar(RouteNames.orderDetail('ord-1')),
        isFalse,
      );
      expect(
        RouteNames.showsBottomBar(RouteNames.trackingService('ord-1')),
        isFalse,
      );
      expect(
        RouteNames.showsBottomBar(RouteNames.quotationDetail('qt-1')),
        isFalse,
      );
      expect(
        RouteNames.showsBottomBar(RouteNames.proofReview('ord-1')),
        isFalse,
      );
      expect(
        RouteNames.showsBottomBar(RouteNames.serviceCompletion('ord-1')),
        isFalse,
      );
      expect(
        RouteNames.showsBottomBar(RouteNames.servicePayment('pay-1')),
        isFalse,
      );

      final protectedTargets = [
        RouteNames.bookings,
        RouteNames.bookingDetail('ord-1'),
        RouteNames.orderDetail('ord-1'),
        RouteNames.trackingService('ord-1'),
        RouteNames.quotationDetail('qt-1'),
        RouteNames.proofReview('ord-1'),
        RouteNames.serviceCompletion('ord-1'),
        RouteNames.servicePayment('pay-1'),
      ];
      for (final target in protectedTargets) {
        expect(
          RouteGuards.isCustomerProtectedRoute(target),
          isTrue,
          reason: '$target should be protected for customer',
        );
        expect(
          RouteGuards.resolveRedirect(
            targetRoute: target,
            role: ServioRole.guest,
          ),
          RouteNames.login,
          reason: 'Guest accessing $target should redirect to login',
        );
        expect(
          RouteGuards.resolveRedirect(
            targetRoute: target,
            role: ServioRole.customer,
          ),
          isNull,
          reason: 'Customer should access $target',
        );
      }
    });

    test('allows Guest on /cart while blocking Guests on Phase 4 protected routes', () {
      expect(
        RouteGuards.resolveRedirect(
          targetRoute: RouteNames.cart,
          role: ServioRole.guest,
        ),
        isNull,
      );
      expect(
        RouteGuards.resolveRedirect(
          targetRoute: RouteNames.cart,
          role: ServioRole.customer,
        ),
        isNull,
      );

      final phase4Protected = [
        RouteNames.checkoutProducts,
        RouteNames.checkoutProductsWith(items: 'prd-1:var-a'),
        RouteNames.productPayment('chk-201'),
        RouteNames.productOrderDetail('prd-ord-201'),
        RouteNames.shipmentTracking('shp-203'),
        RouteNames.spay,
      ];
      for (final target in phase4Protected) {
        expect(
          RouteGuards.isCustomerProtectedRoute(target),
          isTrue,
          reason: '$target should require customer login',
        );
        expect(
          RouteGuards.resolveRedirect(
            targetRoute: target,
            role: ServioRole.guest,
          ),
          RouteNames.login,
          reason: 'Guest accessing $target must redirect to login',
        );
        expect(
          RouteGuards.resolveRedirect(
            targetRoute: target,
            role: ServioRole.customer,
          ),
          isNull,
          reason: 'Customer should access $target',
        );
      }
    });

    test('protects Phase 5 chat, warranty, return, complaint, review, maintenance & account routes while allowing public support info for Guest', () {
      expect(RouteNames.chatRoom('conv-1'), '/chat/conv-1');
      expect(RouteNames.warrantyDetail('wrm-1'), '/warranties/wrm-1');
      expect(RouteNames.returns, '/returns');
      expect(RouteNames.returnsNew, '/returns/new');
      expect(RouteNames.returnDetail('ret-1'), '/returns/ret-1');
      expect(RouteNames.complaintDetail('disp-901'), '/complaints/disp-901');
      expect(RouteNames.orderReview('ord-109'), '/reviews/ord-109');
      expect(RouteNames.maintenanceDetail('mnt-1'), '/maintenance/mnt-1');
      expect(RouteNames.profileAddresses, '/profile/addresses');

      for (final publicInfo in [
        RouteNames.support,
        RouteNames.howItWorks,
        RouteNames.faq,
        RouteNames.contact,
      ]) {
        expect(
          RouteGuards.resolveRedirect(
            targetRoute: publicInfo,
            role: ServioRole.guest,
          ),
          isNull,
          reason: 'Guest must be allowed on $publicInfo',
        );
        expect(RouteNames.showsBottomBar(publicInfo), isFalse);
      }

      for (final protectedRoute in [
        RouteNames.chat,
        RouteNames.chatRoom('conv-1'),
        RouteNames.warranties,
        RouteNames.warrantyDetail('wrm-1'),
        RouteNames.returnsNew,
        RouteNames.returnDetail('ret-1'),
        RouteNames.complaintDetail('disp-901'),
        RouteNames.orderReview('ord-109'),
        RouteNames.maintenance,
        RouteNames.maintenanceDetail('mnt-1'),
        RouteNames.loyalty,
        RouteNames.history,
        RouteNames.favorites,
        RouteNames.recommendations,
        RouteNames.customerProfile,
        RouteNames.customerSettings,
        RouteNames.security,
      ]) {
        expect(
          RouteGuards.isCustomerProtectedRoute(protectedRoute),
          isTrue,
          reason: '$protectedRoute must require customer auth',
        );
        expect(
          RouteGuards.resolveRedirect(
            targetRoute: protectedRoute,
            role: ServioRole.guest,
          ),
          RouteNames.login,
        );
        expect(
          RouteNames.showsBottomBar(protectedRoute),
          isFalse,
        );
      }
    });
  });

  group('AppRouter', () {
    testWidgets('uses custom builders and extracts invitation token query parameter', (tester) async {
      final session = AppSessionController();
      await session.loadInitialState();

      String? receivedToken;
      final router = AppRouter(
        sessionController: session,
        builders: ServioRouteBuilders(
          workerInvitation: (context, args) {
            receivedToken = args.queryParameters['token'];
            return Scaffold(body: Text('Invite: $receivedToken'));
          },
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          onGenerateRoute: router.onGenerateRoute,
          initialRoute: '${RouteNames.workerInvitation}?token=INV-TECH-2026',
        ),
      );

      expect(receivedToken, 'INV-TECH-2026');
      expect(find.text('Invite: INV-TECH-2026'), findsOneWidget);
    });

    testWidgets('redirects protected guest navigation to login with returnUrl', (tester) async {
      final session = AppSessionController();
      await session.loadInitialState();

      String? capturedReturnUrl;
      final router = AppRouter(
        sessionController: session,
        builders: ServioRouteBuilders(
          login: (_, args) {
            capturedReturnUrl = args.queryParameters['returnUrl'];
            return const Scaffold(body: Text('Login Gate'));
          },
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          onGenerateRoute: router.onGenerateRoute,
          initialRoute: RouteNames.workerDashboard,
        ),
      );

      expect(find.text('Login Gate'), findsOneWidget);
      expect(capturedReturnUrl, RouteNames.workerDashboard);
    });

    testWidgets('renders placeholder screen for unwired routes', (tester) async {
      final session = AppSessionController();
      await session.loadInitialState();

      final router = AppRouter(sessionController: session);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          onGenerateRoute: router.onGenerateRoute,
          initialRoute: RouteNames.splash,
        ),
      );

      expect(find.text(RouteNames.splash), findsNWidgets(2));
      expect(
        find.text('Focused Route (Bottom Bar Tersembunyi)'),
        findsOneWidget,
      );
    });

    testWidgets('matches patternBuilders and extracts path + query parameters', (tester) async {
      final session = AppSessionController();
      await session.loadInitialState();

      RouteArguments? capturedArgs;
      final router = AppRouter(
        sessionController: session,
        builders: ServioRouteBuilders(
          patternBuilders: [
            ServioPatternRoute(
              pattern: '/services/:id',
              builder: (_, args) {
                capturedArgs = args;
                return Scaffold(
                  body: Text(
                    'Service ${args.pathParameters['id']} (${args.queryParameters['city']})',
                  ),
                );
              },
            ),
            ServioPatternRoute(
              pattern: '/categories/:id',
              builder: (_, args) {
                capturedArgs = args;
                return Scaffold(
                  body: Text('Category ${args.pathParameters['id']}'),
                );
              },
            ),
            ServioPatternRoute(
              pattern: '/products/:id',
              builder: (_, args) {
                capturedArgs = args;
                return Scaffold(
                  body: Text('Product ${args.pathParameters['id']}'),
                );
              },
            ),
            ServioPatternRoute(
              pattern: '/providers/:id',
              builder: (_, args) {
                capturedArgs = args;
                return Scaffold(
                  body: Text('Provider ${args.pathParameters['id']}'),
                );
              },
            ),
            ServioPatternRoute(
              pattern: '/merchants/:id',
              builder: (_, args) {
                capturedArgs = args;
                return Scaffold(
                  body: Text('Merchant ${args.pathParameters['id']}'),
                );
              },
            ),
            ServioPatternRoute(
              pattern: '/worker/jobs/:id',
              builder: (_, args) {
                capturedArgs = args;
                return Scaffold(
                  body: Text('Job ${args.pathParameters['id']}'),
                );
              },
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          onGenerateRoute: router.onGenerateRoute,
          initialRoute: '${RouteNames.serviceDetail('srv-ac-1')}?city=JKT-BARAT',
        ),
      );

      expect(capturedArgs?.pathParameters['id'], 'srv-ac-1');
      expect(capturedArgs?.queryParameters['city'], 'JKT-BARAT');
      expect(find.text('Service srv-ac-1 (JKT-BARAT)'), findsOneWidget);
    });

    testWidgets('preserves full rawName with query parameters in returnUrl on login redirect', (tester) async {
      final session = AppSessionController();
      await session.loadInitialState();

      String? capturedReturnUrl;
      final router = AppRouter(
        sessionController: session,
        builders: ServioRouteBuilders(
          login: (_, args) {
            capturedReturnUrl = args.queryParameters['returnUrl'];
            return const Scaffold(body: Text('Login Gate'));
          },
        ),
      );

      const targetWithQuery = '/bookings/new?serviceId=srv-1&mode=HOME_SERVICE';
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          onGenerateRoute: router.onGenerateRoute,
          initialRoute: targetWithQuery,
        ),
      );

      expect(find.text('Login Gate'), findsOneWidget);
      expect(capturedReturnUrl, targetWithQuery);
    });
  });
}
