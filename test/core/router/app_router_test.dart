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
  });
}
