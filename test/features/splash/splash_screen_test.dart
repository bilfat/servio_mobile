import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/data/mock/mock_auth_users.dart';
import 'package:servio_mobile/features/splash/screens/splash_screen.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'SplashScreen displays Servio brand + tagline and safely handles early dispose',
    (tester) async {
      final session = AppSessionController();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: SplashScreen(session: session),
        ),
      );
      expect(find.text('Servio'), findsOneWidget);
      expect(find.text('More Than Service, A Better Everyday.'), findsOneWidget);

      // Unmount before 1.8s timer completes to ensure no disposed-context crash
      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      await tester.pump(const Duration(seconds: 2));
    },
  );

  testWidgets('SplashScreen routes to onboarding when hasSeenOnboarding is false', (
    tester,
  ) async {
    final session = AppSessionController();
    String? navigatedRoute;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        initialRoute: RouteNames.splash,
        onGenerateRoute: (settings) {
          if (settings.name == RouteNames.splash) {
            return MaterialPageRoute(
              builder: (_) => SplashScreen(session: session),
            );
          }
          navigatedRoute = settings.name;
          return MaterialPageRoute(
            builder: (_) => Scaffold(body: Text('Route: ${settings.name}')),
          );
        },
      ),
    );

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(navigatedRoute, RouteNames.onboarding);
  });

  testWidgets(
    'SplashScreen routes to login when hasSeenOnboarding is true and role is guest',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        AppSessionController.onboardingStorageKey: true,
      });
      final session = AppSessionController();
      String? navigatedRoute;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          onGenerateRoute: (settings) {
            navigatedRoute = settings.name;
            return MaterialPageRoute(
              builder: (_) => Scaffold(body: Text('Route: ${settings.name}')),
            );
          },
          home: SplashScreen(session: session),
        ),
      );

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(navigatedRoute, RouteNames.login);
    },
  );

  testWidgets('SplashScreen routes authenticated Customer to customerHome', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      AppSessionController.onboardingStorageKey: true,
      AppSessionController.sessionUserStorageKey: jsonEncode(
        MockAuthUsers.demoCustomer.toJson(),
      ),
    });
    final session = AppSessionController();
    String? navigatedRoute;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        initialRoute: RouteNames.splash,
        onGenerateRoute: (settings) {
          if (settings.name == RouteNames.splash) {
            return MaterialPageRoute(
              builder: (_) => SplashScreen(session: session),
            );
          }
          navigatedRoute = settings.name;
          return MaterialPageRoute(
            builder: (_) => Scaffold(body: Text('Route: ${settings.name}')),
          );
        },
      ),
    );

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(navigatedRoute, RouteNames.customerHome);
  });

  testWidgets('SplashScreen routes authenticated Worker to workerDashboard', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      AppSessionController.onboardingStorageKey: true,
      AppSessionController.sessionUserStorageKey: jsonEncode(
        MockAuthUsers.demoWorker.toJson(),
      ),
    });
    final session = AppSessionController();
    String? navigatedRoute;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        onGenerateRoute: (settings) {
          navigatedRoute = settings.name;
          return MaterialPageRoute(
            builder: (_) => Scaffold(body: Text('Route: ${settings.name}')),
          );
        },
        home: SplashScreen(session: session),
      ),
    );

    expect(
      find.text('Dilindungi Escrow S-Pay • Garansi Resmi'),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(navigatedRoute, RouteNames.workerDashboard);
  });
}
