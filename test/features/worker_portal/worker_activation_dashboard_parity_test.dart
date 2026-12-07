import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:servio_mobile/core/router/app_router.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/core/theme/theme_controller.dart';
import 'package:servio_mobile/data/mock/mock_auth_users.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/auth/screens/worker_invitation_screen.dart';
import 'package:servio_mobile/features/auth/screens/worker_quick_activate_screen.dart';
import 'package:servio_mobile/features/worker_dashboard/screens/worker_phase1_shell_screen.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_portal_controller.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_dashboard_screen.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  group('Phase 8 Task 6 — Quick Activate, STAFF Invite, Role Guard & Dashboard Parity', () {
    testWidgets(
      'WorkerQuickActivateScreen (/worker/activate) auto-previews token, activates & navigates to Login',
      (tester) async {
        final session = AppSessionController();
        String? destination;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            onGenerateRoute: (s) {
              destination = s.name;
              return MaterialPageRoute(
                builder: (_) => const Scaffold(body: Text('LoginScreen')),
              );
            },
            home: WorkerQuickActivateScreen(
              session: session,
              initialToken: MockAuthUsers.demoInvitationToken,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Aktivasi Akun Teknisi Bengkel'), findsOneWidget);
        expect(find.textContaining('Bengkel Pengundang: PT Servio Mandiri Teknik'), findsOneWidget);
        expect(find.textContaining('Invarian Single Active Worker'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('worker_quick_password_field')),
          'quickpass123',
        );
        await tester.enterText(
          find.byKey(const Key('worker_quick_confirm_field')),
          'quickpass123',
        );

        final submitBtn = find.text('Aktifkan Akun & Terima Undangan Bengkel');
        await tester.ensureVisible(submitBtn);
        await tester.pumpAndSettle();
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();

        expect(find.text('Akun Teknisi Berhasil Diaktifkan!'), findsOneWidget);
        await tester.tap(find.text('Masuk ke Akun'));
        await tester.pumpAndSettle();
        expect(destination, RouteNames.login);
      },
    );

    testWidgets(
      'WorkerInvitationScreen handles STAFF invitation auto-preview, compact form, and Success Card',
      (tester) async {
        final session = AppSessionController();
        String? destination;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            onGenerateRoute: (s) {
              destination = s.name;
              return MaterialPageRoute(
                builder: (_) => const Scaffold(body: Text('LoginPage')),
              );
            },
            home: WorkerInvitationScreen(session: session),
          ),
        );

        // Typing token directly triggers auto-preview without tapping Periksa Undangan
        await tester.enterText(
          find.byType(TextFormField).first,
          MockAuthUsers.demoStaffInvitationToken,
        );
        await tester.pumpAndSettle();

        expect(find.text('Undangan Staf Terverifikasi'), findsOneWidget);
        expect(find.text('Staf Internal SERVIO'), findsOneWidget);
        // Staff form hides worker-only Tanggal Lahir / SOP checkbox
        expect(find.byType(Checkbox), findsNothing);
        expect(find.text('Aktifkan Akun Staf'), findsOneWidget);

        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(1), 'staffpass123');
        await tester.enterText(fields.at(2), 'staffpass123');

        final submitBtn = find.text('Aktifkan Akun Staf');
        await tester.ensureVisible(submitBtn);
        await tester.pumpAndSettle();
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(find.text('Akun Staf Berhasil Diaktifkan!'), findsOneWidget);
        await tester.tap(find.text('Masuk ke Portal Login'));
        await tester.pumpAndSettle();
        expect(destination, RouteNames.login);
      },
    );

    test('AppRouter routes /worker/activate separately from /auth/invitation', () {
      final session = AppSessionController();
      final theme = ThemeController();
      final builders = ServioRouteBuilders(
        workerInvitation: (_, _) => const Scaffold(body: Text('Invite')),
        workerActivate: (_, _) => const Scaffold(body: Text('QuickActivate')),
      );
      final router = AppRouter(
        sessionController: session,
        themeController: theme,
        builders: builders,
      );
      final match = builders.resolveMatch('/worker/activate');
      expect(match, isNotNull);
      expect(
        router.onGenerateRoute(
          const RouteSettings(name: '/worker/activate?token=INV-TECH-2026'),
        ),
        isNotNull,
      );
    });

    testWidgets(
      'WorkerPhase1ShellScreen redirects non-worker to CustomerHome cleanly',
      (tester) async {
        final session = AppSessionController();
        await session.loadInitialState();
        await session.loginDemoRole(ServioRole.customer);
        String? redirectedTo;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            initialRoute: RouteNames.workerShell,
            onGenerateRoute: (s) {
              if (s.name == RouteNames.workerShell) {
                return MaterialPageRoute(
                  builder: (_) => WorkerPhase1ShellScreen(session: session),
                );
              }
              redirectedTo = s.name;
              return MaterialPageRoute(
                builder: (_) => Scaffold(body: Text('Route:${s.name}')),
              );
            },
          ),
        );
        await tester.pumpAndSettle();
        expect(redirectedTo, RouteNames.customerShell);
      },
    );

    test('WorkerPortalController persists readiness via SharedPreferences', () async {
      final ctrl1 = WorkerPortalController();
      expect(ctrl1.isOnline, isTrue);
      ctrl1.toggleReadiness();
      await Future<void>.delayed(const Duration(milliseconds: 30));
      final ctrl2 = WorkerPortalController();
      await ctrl2.loadReadinessPreference();
      expect(ctrl2.isOnline, isFalse);
    });

    testWidgets(
      'WorkerDashboardScreen Check-In, SOS, Call/WA dialogs, Schedule refresh & K3 ratio pass 360px + 1.3x Dark Mode',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final controller = WorkerPortalController();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.3),
              ),
              child: child!,
            ),
            home: Scaffold(
              body: WorkerDashboardScreen(controller: controller),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Check-In
        final checkInBtn = find.byKey(const Key('dashboard_checkin_button'));
        await tester.ensureVisible(checkInBtn);
        await tester.pumpAndSettle();
        await tester.tap(checkInBtn);
        await tester.pump();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();
        expect(controller.isCheckedIn, isTrue);
        expect(find.text('Siap Bertugas'), findsOneWidget);

        // SOS trigger & cancel
        final sosBtn = find.byKey(const Key('dashboard_sos_button'));
        await tester.ensureVisible(sosBtn);
        await tester.pumpAndSettle();
        await tester.tap(sosBtn);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('dashboard_sos_note_field')),
          'Kabel utama konslet berat',
        );
        await tester.tap(find.text('Kirim Sinyal SOS'));
        await tester.pump();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();
        expect(find.text('SOS AKTIF'), findsOneWidget);

        await tester.ensureVisible(find.text('Batalkan SOS'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Batalkan SOS'));
        await tester.pump();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();
        expect(find.text('SOS AKTIF'), findsNothing);

        // Hero WhatsApp confirmation dialog
        final waBtn = find.text('WhatsApp');
        await tester.ensureVisible(waBtn);
        await tester.pumpAndSettle();
        await tester.tap(waBtn);
        await tester.pumpAndSettle();
        expect(find.text('Koordinasi WhatsApp Pelanggan'), findsOneWidget);
        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();

        // Switch to Tab 2 Schedule -> Sinkron Data & filter counts
        await tester.tap(find.text('Papan Jadwal'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Semua ('), findsOneWidget);
        final syncBtn = find.text('Sinkron Data');
        await tester.ensureVisible(syncBtn);
        await tester.pumpAndSettle();
        await tester.tap(syncBtn);
        await tester.pump();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();
        expect(controller.lastSyncLabel, contains('WIB'));

        // Switch to Tab 3 K3 -> completion formula (20 / 28 = 71% or 20 / (20+ongoing+today+future))
        await tester.tap(find.text('Performa & K3'));
        await tester.pumpAndSettle();
        final expectedTotalAssigned =
            controller.completedMonthCount +
            controller.ongoingOrders.length +
            controller.todayOrders.length +
            controller.futureOrders.length;
        final expectedRate =
            ((controller.completedMonthCount / expectedTotalAssigned) * 100)
                .round();
        expect(find.text('$expectedRate% Penyelesaian'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
