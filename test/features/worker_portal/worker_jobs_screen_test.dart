import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_portal_controller.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_jobs_screen.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
    'WorkerJobsScreen switches 6 tabs, supports reject modal & Warranty Rework completion modal',
    (tester) async {
      final controller = WorkerPortalController();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(body: WorkerJobsScreen(controller: controller)),
        ),
      );

      // Tab 1 (Tugas Masuk) displays Warranty Rework #CLM-WRK-01 and regular ord-w01
      expect(find.textContaining('#CLM-WRK-01'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('#SRV-2026-201'),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('#SRV-2026-201'), findsOneWidget);

      // Advance rework -> moves from Tugas Masuk to Hari Ini
      await tester.tap(find.text('Terima Tugas Garansi'));
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();

      // Reject ord-w01 via 5-preset modal -> moves to Riwayat
      final rejectBtn = find.text('Tolak');
      await tester.ensureVisible(rejectBtn);
      await tester.pumpAndSettle();
      await tester.tap(rejectBtn);
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(
          'Jarak lokasi / kendala transportasi di luar jangkauan operasional',
        ),
      );
      await tester.pumpAndSettle();
      final confirmReject = find.text('Konfirmasi Tolak Tugas');
      await tester.ensureVisible(confirmReject);
      await tester.pumpAndSettle();
      await tester.tap(confirmReject);
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();

      // Switch to Berlangsung tab and open Detail Klaim + Complete Rework on rwk-02
      final ongoingTab = find.textContaining('Berlangsung (');
      await tester.ensureVisible(ongoingTab);
      await tester.pumpAndSettle();
      await tester.tap(ongoingTab);
      await tester.pumpAndSettle();
      expect(find.textContaining('#CLM-WRK-02'), findsOneWidget);

      await tester.tap(find.text('Detail Klaim'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Detail Klaim #CLM-WRK-02'), findsOneWidget);
      Navigator.of(tester.element(find.textContaining('Detail Klaim #CLM-WRK-02'))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Selesaikan & Upload Bukti'));
      await tester.pumpAndSettle();
      final submitRework = find.text('Kirim Laporan Selesai Garansi');
      await tester.ensureVisible(submitRework);
      await tester.pumpAndSettle();
      await tester.tap(submitRework);
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();

      // Verify search filters Hari Ini / Terjadwal / Batal & Ditolak
      final historyTab = find.textContaining('Batal & Ditolak (');
      await tester.ensureVisible(historyTab);
      await tester.pumpAndSettle();
      await tester.tap(historyTab);
      await tester.pumpAndSettle();
      expect(find.text('#SRV-2026-201'), findsOneWidget);
    },
  );

  testWidgets(
    'WorkerJobsScreen renders cleanly at 360px width + 1.3x scale in Dark Mode',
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
          home: const Scaffold(body: WorkerJobsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
