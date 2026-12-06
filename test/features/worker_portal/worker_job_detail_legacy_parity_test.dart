import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_stage_banner.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_timeline_card.dart';
import 'package:servio_mobile/features/service_orders/widgets/simulated_route_map_card.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_portal_controller.dart';
import 'package:servio_mobile/features/worker_portal/models/worker_portal_models.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_job_detail_screen.dart';
import 'package:servio_mobile/features/worker_portal/widgets/worker_activity_history_sheet.dart';
import 'package:servio_mobile/features/worker_portal/widgets/worker_follow_up_draft_sheet.dart';
import 'package:servio_mobile/features/worker_portal/widgets/worker_legacy_decision_sheet.dart';
import 'package:servio_mobile/features/worker_portal/widgets/worker_order_summary_sheet.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Widget buildHarness({
    required String jobId,
    required WorkerPortalController controller,
    ThemeData? theme,
    double width = 390,
    double height = 844,
    double textScale = 1.0,
  }) {
    return MediaQuery(
      data: MediaQueryData(
        size: Size(width, height),
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        theme: theme ?? AppTheme.light(),
        home: WorkerJobDetailScreen(jobId: jobId, controller: controller),
      ),
    );
  }

  group('Phase 8 Task 4 — Stage Banner, Timeline, Modals & 05B Cards', () {
    testWidgets(
      'ServiceStageBanner(isWorkerMode: true), 8-step ServiceTimelineCard, & header Laporkan Kendala work from early stage (ord-w04)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final controller = WorkerPortalController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(jobId: 'ord-w04', controller: controller),
        );
        await tester.pumpAndSettle();

        // Worker-specific StageBanner copy + warranty pill
        expect(find.byType(ServiceStageBanner), findsOneWidget);
        expect(
          find.textContaining('sedang dalam perjalanan ke lokasi pelanggan'),
          findsOneWidget,
        );
        expect(find.textContaining('Garansi 30 Hari'), findsWidgets);

        // Always-accessible header Laporkan Kendala from OTW stage -> persists issue without mutating subStatus
        await tester.tap(
          find.byKey(const Key('worker_header_report_issue_button')),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Laporkan Kendala #SRV-2026-204'), findsOneWidget);
        await tester.enterText(
          find.byKey(const Key('worker_issue_description_field')),
          'Akses jalan masuk kompleks sedang ditutup sementara.',
        );
        await tester.tap(find.text('Kirim Laporan Kendala'));
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();
        final updatedOtw = controller.findJobById('ord-w04')!;
        expect(controller.fieldIssueForJob('ord-w04'), isNotNull);
        expect(updatedOtw.subStatus, ServiceOrderSubStatus.workerOtw);
        expect(updatedOtw.trackingActive, isTrue);
        expect(
          updatedOtw.timeline.any((e) => e.title.startsWith('Kendala Lapangan:')),
          isTrue,
        );
        expect(
          find.byKey(const Key('worker_active_field_issue_banner')),
          findsOneWidget,
        );

        // Customer Contact & Simulated Maps Sheet
        final contactBtn = find.text('Hubungi Pelanggan');
        await tester.scrollUntilVisible(
          contactBtn,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(contactBtn);
        await tester.pumpAndSettle();
        await tester.tap(contactBtn);
        await tester.pumpAndSettle();
        expect(find.text('Telepon Pelanggan (Simulasi)'), findsOneWidget);
        await tester.tap(find.text('Telepon Pelanggan (Simulasi)'));
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();

        final mapsBtn = find.text('Buka Peta Rute');
        await tester.ensureVisible(mapsBtn);
        await tester.pumpAndSettle();
        await tester.tap(mapsBtn);
        await tester.pumpAndSettle();
        expect(find.byType(SimulatedRouteMapCard), findsOneWidget);
        await tester.tap(find.text('Tutup Peta Rute'));
        await tester.pumpAndSettle();

        // 8-step ServiceTimelineCard embedded
        final timeline = find.byType(ServiceTimelineCard);
        await tester.scrollUntilVisible(
          timeline,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(timeline, findsOneWidget);
        expect(find.text('Pesanan Dibuat'), findsOneWidget);
        expect(find.text('Selesai & Garansi'), findsOneWidget);
      },
    );

    testWidgets(
      'WorkerOrderSummarySheet copies orderNumber, WorkerActivityHistorySheet shows future steps, & Diagnosis/Proof detail cards work (ord-w09)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        String? copiedText;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
              if (call.method == 'Clipboard.setData') {
                copiedText = (call.arguments as Map)['text'] as String?;
              }
              return null;
            });
        addTearDown(
          () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null),
        );

        final controller = WorkerPortalController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(jobId: 'ord-w09', controller: controller),
        );
        await tester.pumpAndSettle();

        // Open Summary Modal
        await tester.tap(find.text('Ringkasan Order'));
        await tester.pumpAndSettle();
        expect(find.byType(WorkerOrderSummarySheet), findsOneWidget);
        await tester.tap(find.byKey(const Key('worker_summary_copy_button')));
        await tester.pumpAndSettle();
        expect(copiedText, '#SRV-2026-209');
        expect(find.text('Tersalin!'), findsOneWidget);
        FloatingToast.dismiss();
        await tester.pumpAndSettle();

        // Switch summary tab
        final tabG = find.text('G. Pembayaran & Escrow');
        await tester.ensureVisible(tabG);
        await tester.pumpAndSettle();
        await tester.tap(tabG);
        await tester.pumpAndSettle();
        expect(find.textContaining('Administrasi Escrow'), findsOneWidget);
        await tester.tap(find.text('Tutup Ringkasan'));
        await tester.pumpAndSettle();

        // Open Activity History Modal
        await tester.tap(find.text('Riwayat Aktivitas'));
        await tester.pumpAndSettle();
        expect(find.byType(WorkerActivityHistorySheet), findsOneWidget);
        expect(
          find.text('Rencana Alur Berikutnya (Tahapan Masa Depan)'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Penutupan Kunjungan Fisik oleh Teknisi'),
          findsOneWidget,
        );
        await tester.tap(find.text('Tutup Riwayat'));
        await tester.pumpAndSettle();

        // Open Full Diagnosis Modal from Diagnosis Card
        final fullDiagBtn = find.text('Buka Rincian Penuh');
        await tester.scrollUntilVisible(
          fullDiagBtn,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(fullDiagBtn);
        await tester.pumpAndSettle();
        await tester.tap(fullDiagBtn);
        await tester.pumpAndSettle();
        expect(find.text('Rincian Penuh Diagnosa (v1)'), findsOneWidget);
        await tester.tap(find.text('Tutup Rincian'));
        await tester.pumpAndSettle();

        // Proof card & Financial Summary Card
        final proofHeading = find.text('Bukti Hasil Pekerjaan & Pengujian');
        await tester.scrollUntilVisible(
          proofHeading,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(proofHeading, findsOneWidget);
        final finHeading = find.text('Ringkasan Pekerjaan Teknisi');
        await tester.scrollUntilVisible(
          finHeading,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(finHeading, findsOneWidget);
        expect(find.textContaining('Nilai Jasa & Bahan Disetujui'), findsOneWidget);
        expect(find.textContaining('Potongan Platform'), findsNothing);
      },
    );

    testWidgets(
      'Cancelled/Rejected card + S-Pay 100% refund & WorkerFollowUpDraftSheet validation/confirm (ord-w12)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final controller = WorkerPortalController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(jobId: 'ord-w12', controller: controller),
        );
        await tester.pumpAndSettle();

        // S-Pay 100% refund pill on banner + rose card
        expect(find.textContaining('Refund 100% S-Pay'), findsWidgets);
        final refundCardTitle =
            find.text('Jaminan S-Pay 100% Refund (Section 50)');
        await tester.scrollUntilVisible(
          refundCardTitle,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(refundCardTitle, findsOneWidget);
        final followUpCardTitle =
            find.text('Tersedia Opsi Lanjutkan Perbaikan');
        await tester.scrollUntilVisible(
          followUpCardTitle,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(followUpCardTitle, findsOneWidget);

        // Open Follow-Up Draft Modal from card CTA
        final followUpBtn = find.text('Lanjutkan Perbaikan').last;
        await tester.ensureVisible(followUpBtn);
        await tester.pumpAndSettle();
        await tester.tap(followUpBtn);
        await tester.pumpAndSettle();
        expect(find.byType(WorkerFollowUpDraftSheet), findsOneWidget);
        expect(find.text('Bebas Biaya Diagnosis Ulang (Rp 0)'), findsOneWidget);
        expect(
          find.text('Relay Overload Kompresor Chiller 3 Phase'),
          findsOneWidget,
        );

        // Submit without checkboxes -> shows validation
        final confirmBtn = find.text('Konfirmasi Lanjutkan Perbaikan');
        await tester.ensureVisible(confirmBtn);
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();
        expect(
          find.text('Centang kedua kotak konfirmasi sebelum melanjutkan.'),
          findsOneWidget,
        );

        // Check both checkboxes & submit
        await tester.tap(find.byKey(const Key('worker_followup_check_condition')));
        await tester.tap(find.byKey(const Key('worker_followup_check_sparepart')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(confirmBtn);
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();

        expect(
          controller
              .findJobById('ord-w12')!
              .timeline
              .any((e) => e.title.contains('Jadwal Lanjutan Bebas Survei')),
          isTrue,
        );
      },
    );
  });

  group('Phase 8 Task 4 — Legacy Workspace (SRV-2026-001) & 360px Dark Mode', () {
    testWidgets(
      'SRV-2026-001 renders 10-stage stepper, markJobReady, SOP checklist, AI context, Provider Auth > Rp 100.000, One Receipt & Delay modal',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final controller = WorkerPortalController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(jobId: 'SRV-2026-001', controller: controller),
        );
        await tester.pumpAndSettle();

        expect(find.text('LEGACY WORKSPACE'), findsOneWidget);
        final legacyHeading = find.text('Legacy Decision Workspace');
        await tester.scrollUntilVisible(
          legacyHeading,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(legacyHeading, findsOneWidget);

        // Scroll to markJobReady & tap
        final readyBtn = find.byKey(const Key('legacy_mark_ready_button'));
        await tester.scrollUntilVisible(
          readyBtn,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await Scrollable.ensureVisible(
          tester.element(readyBtn),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        await tester.tap(readyBtn);
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();
        expect(controller.isJobReadyConfirmed('SRV-2026-001'), isTrue);

        // AI Preparation Context & boundary disclaimer
        expect(
          find.text('AI Service Analysis & Persiapan Pra-Servis'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Worker tetap Timeline Owner'),
          findsOneWidget,
        );

        // Toggle SOP Step
        final sopStep2 = find.byKey(const Key('legacy_sop_step_sop-2'));
        await tester.scrollUntilVisible(
          sopStep2,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await Scrollable.ensureVisible(
          tester.element(sopStep2),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        expect(find.text('Wajib Foto'), findsWidgets);
        await tester.tap(sopStep2);
        await tester.pumpAndSettle();
        expect(find.text('1 / 4 SOP Selesai'), findsOneWidget);

        // Delay modal +30 Menit -> increments trackingEtaMinutes & adds timeline event
        final beforeEta = controller.findJobById('SRV-2026-001')!.trackingEtaMinutes;
        final delayBtn = find.byKey(const Key('legacy_delay_info_button'));
        await tester.scrollUntilVisible(
          delayBtn,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await Scrollable.ensureVisible(
          tester.element(delayBtn),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        await tester.tap(delayBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.text('+30 Menit'));
        await tester.tap(find.text('Kirim Info Keterlambatan'));
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();
        final afterDelayJob = controller.findJobById('SRV-2026-001')!;
        expect(afterDelayJob.trackingEtaMinutes, greaterThan(beforeEta));
        expect(
          afterDelayJob.timeline.any(
            (e) => e.title == 'Keterlambatan Dilaporkan (+30 Menit)',
          ),
          isTrue,
        );
        expect(find.textContaining('Rp 180.000'), findsWidgets);

        // Open WorkerDiagnosisDecisionSheet
        final decisionBtn = find.byKey(
          const Key('legacy_open_decision_workspace_button'),
        );
        await tester.scrollUntilVisible(
          decisionBtn,
          -250,
          scrollable: find.byType(Scrollable).first,
        );
        await Scrollable.ensureVisible(
          tester.element(decisionBtn),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        await tester.tap(decisionBtn);
        await tester.pumpAndSettle();
        expect(find.byType(WorkerDiagnosisDecisionSheet), findsOneWidget);

        // Switch presence & add work > Rp 100.000 -> Provider Auth Gate
        await tester.tap(find.text('Tidak Hadir (ABSENT)'));
        final toggleAddBtn = find.byKey(
          const Key('legacy_toggle_add_work_button'),
        );
        await Scrollable.ensureVisible(
          tester.element(toggleAddBtn),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        await tester.tap(toggleAddBtn);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('legacy_add_work_title_field')),
          'Pengelasan Kondensor',
        );
        await tester.enterText(
          find.byKey(const Key('legacy_add_work_price_field')),
          '150000',
        );
        final confirmAddBtn = find.byKey(
          const Key('legacy_confirm_add_work_button'),
        );
        await Scrollable.ensureVisible(
          tester.element(confirmAddBtn),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        await tester.tap(confirmAddBtn);
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();

        final authBtn = find.byKey(const Key('legacy_provider_auth_button'));
        await Scrollable.ensureVisible(
          tester.element(authBtn),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        expect(find.text('AJUKAN OTORISASI KE PROVIDER'), findsOneWidget);
        await tester.tap(authBtn);
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Otorisasi Biaya Tambahan (> Rp 100.000) Diajukan'),
          findsOneWidget,
        );

        // Select Partner Store + Criticality + One Receipt -> Close & Re-open to verify persistence
        final partnerOption = find.text('Cari dari Toko Partner');
        await Scrollable.ensureVisible(
          tester.element(partnerOption),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        await tester.tap(partnerOption);
        await tester.pumpAndSettle();
        expect(find.text('Wajib (Mandatory)'), findsOneWidget);
        expect(
          find.text('4. One Receipt (Order Jasa + Order Produk)'),
          findsOneWidget,
        );
        await tester.tap(find.text('Selesai Tinjau Keputusan'));
        await tester.pumpAndSettle();

        final savedLegacy = controller.decisionSnapshotForJob('SRV-2026-001');
        expect(savedLegacy.presenceMode, 'ABSENT');
        expect(savedLegacy.providerAuthStatus, 'SUBMITTED');
        expect(savedLegacy.sparepartChoice, LegacySparepartChoice.partnerStore);
        expect(
          controller.findJobById('SRV-2026-001')!.timeline.any(
            (e) => e.title.contains('Otorisasi Biaya Tambahan'),
          ),
          isTrue,
        );

        await tester.tap(decisionBtn);
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Otorisasi Biaya Tambahan (> Rp 100.000) Diajukan'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '360px + 1.3x textScaler Dark Mode renders WorkerJobDetailScreen (SRV-2026-001 & ord-w12) & all modals with zero overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final controller = WorkerPortalController();
        addTearDown(controller.dispose);

        for (final id in const ['SRV-2026-001', 'ord-w12']) {
          await tester.pumpWidget(
            buildHarness(
              jobId: id,
              controller: controller,
              theme: AppTheme.dark(),
              width: 360,
              height: 740,
              textScale: 1.3,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final scrollable = find.byType(Scrollable).first;
          await tester.fling(scrollable, const Offset(0, -600), 1000);
          await tester.pumpAndSettle();
          await tester.fling(scrollable, const Offset(0, -600), 1000);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }

        // Open Summary, History, & Follow-up modals at 360px + 1.3x Dark Mode
        final summaryBtn = find.text('Ringkasan Order');
        await tester.scrollUntilVisible(
          summaryBtn,
          -400,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(summaryBtn);
        await tester.pumpAndSettle();
        await tester.tap(summaryBtn);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Tutup Ringkasan'));
        await tester.pumpAndSettle();

        final historyBtn = find.text('Riwayat Aktivitas');
        await tester.ensureVisible(historyBtn);
        await tester.pumpAndSettle();
        await tester.tap(historyBtn);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Tutup Riwayat'));
        await tester.pumpAndSettle();

        final followUpBtn = find.text('Lanjutkan Perbaikan').first;
        await tester.ensureVisible(followUpBtn);
        await tester.pumpAndSettle();
        await tester.tap(followUpBtn);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();

        // Also verify WorkerDiagnosisDecisionSheet on SRV-2026-001 at 360px + 1.3x Dark Mode
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 740),
              textScaler: TextScaler.linear(1.3),
            ),
            child: MaterialApp(
              key: const ValueKey('dark-legacy-360'),
              theme: AppTheme.dark(),
              home: WorkerJobDetailScreen(
                jobId: 'SRV-2026-001',
                controller: controller,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final legacyDecisionBtn = find.byKey(
          const Key('legacy_open_decision_workspace_button'),
        );
        await tester.scrollUntilVisible(
          legacyDecisionBtn,
          350,
          scrollable: find.byType(Scrollable).first,
        );
        await Scrollable.ensureVisible(
          tester.element(legacyDecisionBtn),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        await tester.tap(legacyDecisionBtn);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
