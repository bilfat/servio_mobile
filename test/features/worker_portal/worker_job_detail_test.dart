import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_portal_controller.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_job_detail_screen.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
    'WorkerJobDetailScreen runs Diagnosis (customerOwn Rp0 + IN_PERSON), Finish Work validation, Close Visit & Report Issue',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final controller = WorkerPortalController();

      // Open ord-w05 (workerArrived) and run IN_PERSON diagnosis -> executing
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: WorkerJobDetailScreen(
            jobId: 'ord-w05',
            controller: controller,
          ),
        ),
      );

      await tester.tap(find.text('Mulai Pemeriksaan Unit'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('worker_diagnosis_findings_field')),
        'MCB dapur longgar dan perlu penggantian komponen milik pelanggan',
      );
      final modalScrollable = find
          .ancestor(
            of: find.byKey(const Key('diag_add_part_button')),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.drag(modalScrollable, const Offset(0, -350));
      await tester.pumpAndSettle();
      final ownPartChip = find.text('Milik Sendiri (Rp 0)');
      await tester.ensureVisible(ownPartChip);
      await tester.pumpAndSettle();
      await tester.tap(ownPartChip);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('diag_part_name_field')),
        'MCB Schneider Pelanggan',
      );
      final addPartBtn = find.byKey(const Key('diag_add_part_button'));
      await tester.drag(modalScrollable, const Offset(0, -250));
      await tester.pumpAndSettle();
      await tester.ensureVisible(addPartBtn);
      await tester.pumpAndSettle();
      await tester.tap(addPartBtn);
      await tester.pumpAndSettle();
      expect(find.textContaining('Rp 0'), findsWidgets);

      final agreeCheckbox = find.byType(CheckboxListTile);
      await tester.drag(modalScrollable, const Offset(0, -350));
      await tester.pumpAndSettle();
      await tester.ensureVisible(agreeCheckbox);
      await tester.pumpAndSettle();
      final cbWidget = tester.widget<CheckboxListTile>(agreeCheckbox);
      if (cbWidget.value != true) {
        await tester.tap(agreeCheckbox);
        await tester.pumpAndSettle();
      }

      final submitDiag = find.text('Simpan & Mulai Pengerjaan');
      await tester.drag(modalScrollable, const Offset(0, -250));
      await tester.pumpAndSettle();
      await tester.ensureVisible(submitDiag);
      await tester.pumpAndSettle();
      await tester.tap(submitDiag);
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();

      // Now in EXECUTING state -> Finish Work validates BEFORE & AFTER photos
      expect(
        controller.findJobById('ord-w05')?.diagnosis?.spareparts.first.source,
        SparepartSource.customerOwn,
      );
      expect(
        controller.findJobById('ord-w05')?.diagnosis?.spareparts.first.effectiveUnitPrice,
        0,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('worker_job_sticky_footer')),
          matching: find.text('Selesaikan Pengerjaan Fisik'),
        ),
        findsOneWidget,
      );
      expect(find.text('Kelola Sparepart & Material'), findsOneWidget);
      // Summary card displays labor + parts without platform fee deduction labels
      final summaryHeading = find.textContaining('Ringkasan Pekerjaan Teknisi');
      await tester.scrollUntilVisible(
        summaryHeading,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(summaryHeading, findsOneWidget);
      expect(find.textContaining('Potongan Platform'), findsNothing);

      // Sticky footer stays accessible even while scrolled down
      final finishBtn = find.descendant(
        of: find.byKey(const Key('worker_job_sticky_footer')),
        matching: find.text('Selesaikan Pengerjaan Fisik'),
      );
      await tester.tap(finishBtn);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('worker_finish_summary_field')),
        'Pemasangan MCB selesai rapi',
      );
      await tester.enterText(
        find.byKey(const Key('worker_finish_test_results_field')),
        'Tegangan stabil 222V',
      );
      await tester.enterText(
        find.byKey(const Key('worker_finish_voltage_field')),
        '222',
      );
      await tester.enterText(
        find.byKey(const Key('worker_finish_ampere_field')),
        '3.8',
      );
      final afterPhotoChip = find.text('after_unit_normal.jpg');
      await tester.scrollUntilVisible(
        afterPhotoChip,
        -150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(afterPhotoChip);
      await tester.pumpAndSettle();
      await tester.tap(afterPhotoChip);
      await tester.pumpAndSettle();
      final submitFinish = find.text('Kirim Bukti Selesai Pengerjaan');
      await tester.scrollUntilVisible(
        submitFinish,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(submitFinish);
      await tester.pumpAndSettle();
      await tester.tap(submitFinish);
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();

      // Unified optional readings persisted to both proofForJob and ServiceOrderModel.proof
      final savedProof = controller.proofForJob('ord-w05');
      expect(savedProof.voltage, '222');
      expect(savedProof.currentAmpere, '3.8');
      final orderProofParams =
          controller.findJobById('ord-w05')!.proof!.testedParameters;
      expect(orderProofParams.any((p) => p.value == '222 V'), isTrue);
      expect(orderProofParams.any((p) => p.value == '3.8 A'), isTrue);
      expect(find.text('Kelola Sparepart & Material'), findsNothing);

      // Now unpaid -> Laporkan Kendala Pembayaran visible in sticky footer
      final reportPayIssueBtn = find.descendant(
        of: find.byKey(const Key('worker_job_sticky_footer')),
        matching: find.text('Laporkan Kendala Pembayaran'),
      );
      expect(reportPayIssueBtn, findsOneWidget);
      await tester.tap(reportPayIssueBtn);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('worker_issue_description_field')),
        'Pelanggan meminta penundaan QRIS karena koneksi bank gangguan',
      );
      final submitIssue = find.text('Kirim Laporan Kendala');
      await tester.ensureVisible(submitIssue);
      await tester.pumpAndSettle();
      await tester.tap(submitIssue);
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();

      final closedHeadline = find.textContaining(
        'Kunjungan Ditutup — Menunggu Konfirmasi Pelanggan',
      );
      await tester.scrollUntilVisible(
        closedHeadline,
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(closedHeadline, findsOneWidget);
    },
  );

  testWidgets(
    'WorkerJobDetailScreen closes paid visit (ord-w09) and renders cleanly at 360px + 1.3x Dark Mode',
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
          home: WorkerJobDetailScreen(jobId: 'ord-w09', controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final closeBtn = find.text('Akhiri Kunjungan (Tutup Kunjungan)');
      await tester.ensureVisible(closeBtn);
      await tester.pumpAndSettle();
      await tester.tap(closeBtn);
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();
      final closedHeadline = find.textContaining(
        'Kunjungan Ditutup — Menunggu Konfirmasi Pelanggan',
      );
      await tester.scrollUntilVisible(
        closedHeadline,
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(closedHeadline, findsOneWidget);
    },
  );
}
