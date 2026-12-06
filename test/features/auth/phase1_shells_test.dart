import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/app_spacing.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/core/theme/theme_controller.dart';
import 'package:servio_mobile/features/account/screens/customer_account_hub_tab.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/customer_home/screens/customer_phase1_shell_screen.dart';
import 'package:servio_mobile/features/worker_dashboard/screens/worker_phase1_shell_screen.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_profile_hub_screen.dart';
import 'package:servio_mobile/shared/widgets/glass_container.dart';
import 'package:servio_mobile/shared/widgets/theme_switcher_tile.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'CustomerPhase1ShellScreen displays 5 tabs, Gojek categories, and live ThemeSwitcherTile in Akun',
    (tester) async {
      final session = AppSessionController();
      final themeController = ThemeController();

      await tester.pumpWidget(
        ListenableBuilder(
          listenable: themeController,
          builder: (context, _) => MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: themeController.themeMode,
            home: CustomerPhase1ShellScreen(
              session: session,
              themeController: themeController,
            ),
          ),
        ),
      );

      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Tanya AI'), findsWidgets);
      expect(find.text('Pesanan'), findsOneWidget);
      expect(find.text('Notif'), findsOneWidget);
      expect(find.text('Akun'), findsOneWidget);
      expect(find.text('Repair & Teknis'), findsOneWidget);
      expect(find.text('Sparepart Asli'), findsOneWidget);

      await tester.tap(find.text('Akun'));
      await tester.pumpAndSettle();

      final switcher = find.byType(ThemeSwitcherTile);
      await tester.scrollUntilVisible(
        switcher,
        300,
        scrollable: find.descendant(
          of: find.byType(CustomerAccountHubTab),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.ensureVisible(switcher);
      await tester.pumpAndSettle();

      expect(switcher, findsOneWidget);
      await tester.tap(find.text('Gelap'));
      await tester.pumpAndSettle();
      expect(themeController.themeMode, ThemeMode.dark);
    },
  );

  testWidgets(
    'WorkerPhase1ShellScreen toggles readiness status and logs out from Profil',
    (tester) async {
      final session = AppSessionController();
      await session.loginDemoRole(ServioRole.worker);
      final themeController = ThemeController();
      String? destination;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          onGenerateRoute: (settings) {
            destination = settings.name;
            return MaterialPageRoute(
              builder: (_) => const Scaffold(body: Text('LoginScreen')),
            );
          },
          home: WorkerPhase1ShellScreen(
            session: session,
            themeController: themeController,
          ),
        ),
      );

      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('Pekerjaan'), findsOneWidget);
      expect(find.text('Chat'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);
      expect(find.text('Siap Bertugas'), findsOneWidget);

      await tester.tap(find.text('Siap Bertugas'));
      await tester.pumpAndSettle();
      expect(find.text('Istirahat'), findsOneWidget);
      expect(find.text('Status diubah ke Istirahat.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();

      final profileScroll = find
          .descendant(
            of: find.byType(WorkerProfileHubScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      final switcher = find.byType(ThemeSwitcherTile);
      await tester.scrollUntilVisible(switcher, 250, scrollable: profileScroll);
      await tester.ensureVisible(switcher);
      await tester.pumpAndSettle();
      expect(switcher, findsOneWidget);

      final logoutBtn = find.text('Keluar Akun');
      await tester.scrollUntilVisible(
        logoutBtn,
        250,
        scrollable: profileScroll,
      );
      await tester.ensureVisible(logoutBtn);
      await tester.pumpAndSettle();
      await tester.tap(logoutBtn);
      await tester.pumpAndSettle();

      expect(destination, RouteNames.login);
      expect(session.isGuest, isTrue);
    },
  );

  testWidgets(
    'CustomerPhase1AccountTab respects top SafeArea inset on notched devices',
    (tester) async {
      final session = AppSessionController();
      final themeController = ThemeController();
      const topInset = 44.0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: const EdgeInsets.only(top: topInset, bottom: 20.0),
            ),
            child: child!,
          ),
          home: CustomerPhase1ShellScreen(
            session: session,
            themeController: themeController,
            initialTabIndex: 4,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final profileCardTopLeft = tester.getTopLeft(
        find.byType(GlassContainer).first,
      );
      expect(profileCardTopLeft.dy, greaterThanOrEqualTo(topInset + AppSpacing.lg));
    },
  );

  testWidgets(
    'WorkerPhase1ShellScreen renders Dashboard KPI grid and Profil badge rows without overflow on 360px at 1.3x scale',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final session = AppSessionController();
      await session.loginDemoRole(ServioRole.worker);
      final themeController = ThemeController();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: WorkerPhase1ShellScreen(
            session: session,
            themeController: themeController,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sedang Berlangsung'), findsOneWidget);
      expect(find.textContaining('#SRV-2026-204'), findsOneWidget);
      expect(find.textContaining('10:00 WIB'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();

      expect(find.text('Akun Terverifikasi'), findsOneWidget);
      expect(find.textContaining('WRK-001'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}
