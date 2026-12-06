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
    test('showsBottomBar matches Customer & Worker shell routes only', () {
      expect(RouteNames.showsBottomBar(RouteNames.customerHome), isTrue);
      expect(RouteNames.showsBottomBar(RouteNames.smartDiscovery), isTrue);
      expect(RouteNames.showsBottomBar(RouteNames.workerDashboard), isTrue);
      expect(RouteNames.showsBottomBar(RouteNames.workerProfile), isTrue);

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
