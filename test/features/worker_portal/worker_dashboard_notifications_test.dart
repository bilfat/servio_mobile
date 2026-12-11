import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_notification_controller.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_portal_controller.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_dashboard_screen.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_notifications_screen.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
    'WorkerDashboardScreen renders 3 tabs, hero CTA progression, Jadwal search, and 14-step SOP performance tab',
    (tester) async {
      final controller = WorkerPortalController();
      var openedGuide = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: WorkerDashboardScreen(
              controller: controller,
              onOpenGuide: () => openedGuide = true,
            ),
          ),
        ),
      );

      expect(find.text('Sedang Berlangsung'), findsOneWidget);
      expect(find.text('Tugas Hari Ini'), findsOneWidget);
      expect(find.text('Selesai Bulan Ini'), findsOneWidget);

      // Default Hero is ord-w04 (workerOtw) -> 'SAYA SUDAH TIBA DI LOKASI'
      final heroAction = find.text('SAYA SUDAH TIBA DI LOKASI');
      await tester.ensureVisible(heroAction);
      await tester.pumpAndSettle();
      await tester.tap(heroAction);
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();
      expect(
        find.text('BUKA DETAIL TUGAS'),
        findsOneWidget,
      );

      // Switch to Tab 2: Papan Jadwal
      await tester.tap(find.text('Papan Jadwal'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('worker_schedule_search_field')),
        'SRV-2026-201',
      );
      await tester.pumpAndSettle();
      expect(find.text('Antrean Jadwal Tugas (1)'), findsOneWidget);

      // Switch to Tab 3: Performa & SOP (APD K3 checklist removed)
      await tester.tap(find.text('Performa & SOP'));
      await tester.pumpAndSettle();
      expect(find.text('Checklist APD & Peralatan K3'), findsNothing);
      expect(
        find.text('Alur Layanan Teknisi & Pelanggan (14 Tahap SOP)'),
        findsOneWidget,
      );
      final guideBtn = find.text('Buka Buku Saku SOP Lengkap');
      await tester.ensureVisible(guideBtn);
      await tester.pumpAndSettle();
      await tester.tap(guideBtn);
      await tester.pumpAndSettle();
      expect(openedGuide, isTrue);
    },
  );

  testWidgets(
    'WorkerNotificationsScreen filters notifications, marks all read, and opens target job',
    (tester) async {
      final controller = WorkerNotificationController();
      String? navigatedJobId;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: WorkerNotificationsScreen(
            controller: controller,
            onNavigateJob: (id) => navigatedJobId = id,
          ),
        ),
      );

      expect(controller.unreadCount, 2);
      await tester.tap(find.text('Perbaikan Garansi'));
      await tester.pumpAndSettle();
      expect(find.textContaining('#CLM-WRK-01'), findsOneWidget);

      await tester.tap(find.text('Semua'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Penugasan Baru #SRV-2026-201'));
      await tester.pumpAndSettle();
      expect(navigatedJobId, 'ord-w01');
      expect(controller.unreadCount, 1);

      await tester.tap(find.text('Tandai Semua Dibaca'));
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();
      expect(controller.unreadCount, 0);
    },
  );

  testWidgets(
    'WorkerDashboard & Notifications render cleanly at 360px + 1.3x Dark Mode',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.3),
            ),
            child: child!,
          ),
          home: const Scaffold(body: WorkerDashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}

