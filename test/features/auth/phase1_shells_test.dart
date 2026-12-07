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
import 'package:servio_mobile/features/account/screens/customer_settings_screen.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/customer_home/screens/customer_phase1_shell_screen.dart';
import 'package:servio_mobile/features/worker_dashboard/screens/worker_phase1_shell_screen.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_profile_hub_screen.dart';
import 'package:servio_mobile/shared/widgets/glass_container.dart';
import 'package:servio_mobile/shared/widgets/telegram_bottom_bar.dart';
import 'package:servio_mobile/shared/widgets/theme_switcher_tile.dart';
import 'package:servio_mobile/shared/widgets/worker_top_header.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'CustomerPhase1ShellScreen displays 5 Phase-9 tabs, Gojek categories, and toggles Dark Mode in Pengaturan',
    (tester) async {
      final session = AppSessionController();
      final themeController = ThemeController();
      addTearDown(() {
        session.dispose();
        themeController.dispose();
      });

      await tester.pumpWidget(
        ListenableBuilder(
          listenable: themeController,
          builder: (context, _) => MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: themeController.themeMode,
            onGenerateRoute: (settings) {
              if (settings.name == RouteNames.customerSettings) {
                return MaterialPageRoute<void>(
                  settings: settings,
                  builder: (_) => CustomerSettingsScreen(
                    session: session,
                    themeController: themeController,
                    onLogout: () {},
                  ),
                );
              }
              return null;
            },
            home: CustomerPhase1ShellScreen(
              session: session,
              themeController: themeController,
            ),
          ),
        ),
      );

      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Jasa'), findsOneWidget);
      expect(find.text('Tanya AI'), findsOneWidget);
      expect(find.text('Produk'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);
      expect(find.text('Repair & Teknis'), findsOneWidget);
      expect(find.text('Sparepart Asli'), findsOneWidget);

      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();

      expect(find.byType(CustomerAccountHubTab), findsOneWidget);
      expect(find.byType(ThemeSwitcherTile), findsNothing);

      await tester.tap(find.byTooltip('Pengaturan'));
      await tester.pumpAndSettle();

      expect(find.byType(CustomerSettingsScreen), findsOneWidget);
      await tester.tap(find.byKey(const Key('settings_dark_mode_switch')));
      await tester.pumpAndSettle();
      expect(themeController.themeMode, ThemeMode.dark);
    },
  );

  testWidgets(
    'WorkerPhase1ShellScreen opens 5-item Sidebar Drawer, switches pages, toggles readiness, and logs out cleanly',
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

      final headerReadiness = find.descendant(
        of: find.byType(WorkerTopHeader),
        matching: find.text('Siap Bertugas'),
      );
      expect(find.byType(TelegramBottomBar), findsNothing);
      expect(find.text('Dashboard'), findsOneWidget);
      expect(headerReadiness, findsOneWidget);

      await tester.tap(headerReadiness);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(WorkerTopHeader),
          matching: find.text('Istirahat'),
        ),
        findsOneWidget,
      );
      expect(find.text('Status diubah ke Istirahat.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      // Open 3-line Sidebar Drawer & verify single grouped section headers + all 5 Website menu items
      await tester.tap(find.byKey(const ValueKey('worker_sidebar_menu_btn')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(Drawer),
          matching: find.text('PEKERJAAN'),
        ),
        findsOneWidget,
      );
      expect(find.text('Pekerjaan Saya'), findsOneWidget);
      expect(find.text('Chat Pelanggan'), findsOneWidget);
      expect(find.text('Bantuan & SOP'), findsOneWidget);
      expect(find.text('Profil & Portofolio'), findsOneWidget);

      final profilItem = find.text('Profil & Portofolio');
      await tester.ensureVisible(profilItem);
      await tester.pumpAndSettle();
      await tester.tap(profilItem);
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

      await tester.tap(find.byKey(const ValueKey('worker_sidebar_menu_btn')));
      await tester.pumpAndSettle();
      final profilItem = find.text('Profil & Portofolio');
      await tester.ensureVisible(profilItem);
      await tester.pumpAndSettle();
      await tester.tap(profilItem);
      await tester.pumpAndSettle();

      expect(find.text('Akun Terverifikasi'), findsOneWidget);
      expect(find.textContaining('WRK-001'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}
