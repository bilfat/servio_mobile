import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_stage_banner.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_timeline_card.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_portal_controller.dart';
import 'package:servio_mobile/features/worker_portal/models/worker_portal_enums.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_job_detail_screen.dart';
import 'package:servio_mobile/features/worker_portal/widgets/worker_activity_history_sheet.dart';
import 'package:servio_mobile/features/worker_portal/widgets/worker_follow_up_draft_sheet.dart';
import 'package:servio_mobile/features/worker_portal/widgets/worker_order_summary_sheet.dart';
import 'package:servio_mobile/shared/services/osrm_route_service.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:servio_mobile/shared/widgets/servio_route_map_card.dart';

class _WorkerMemoryTileProvider extends TileProvider {
  _WorkerMemoryTileProvider() : super(headers: <String, String>{});

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    return MemoryImage(TileProvider.transparentImage);
  }
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    ServioRouteMapCard.debugTileProvider = _WorkerMemoryTileProvider();
    ServioRouteMapCard.debugRouteFetcher = (from, to) async => OsrmRouteResult(
          points: <LatLng>[from, to],
          distanceKm: 2.8,
          durationMinutes: 10,
          isFallbackStraightLine: false,
        );
  });

  tearDown(() {
    ServioRouteMapCard.debugTileProvider = null;
    ServioRouteMapCard.debugRouteFetcher = null;
    FloatingToast.dismiss();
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
        expect(find.text('Telepon Pelanggan'), findsOneWidget);
        expect(find.text('WhatsApp Pelanggan'), findsOneWidget);
        await tester.tap(find.text('Telepon Pelanggan'));
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();

        final mapsBtn = find.text('Buka Peta Rute');
        await tester.ensureVisible(mapsBtn);
        await tester.pumpAndSettle();
        await tester.tap(mapsBtn);
        await tester.pumpAndSettle();
        expect(find.byType(ServioRouteMapCard), findsOneWidget);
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
        final refundCardTitle = find.text('Jaminan S-Pay 100% Refund');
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

        // Open Follow-Up Draft Modal from card CTA (Proposal-Only)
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

        // Submit without notes (< 3 chars) -> shows validation
        final submitBtn = find.byKey(const Key('worker_followup_submit_btn'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();
        expect(
          find.text('Catatan alasan lanjutan wajib diisi minimal 3 karakter.'),
          findsOneWidget,
        );

        // Fill notes & submit proposal
        await tester.enterText(
          find.byKey(const Key('worker_followup_notes_field')),
          'Menunggu kedatangan Relay Overload 3 Phase dari gudang mitra',
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();

        expect(
          controller.findJobById('ord-w12')?.followUpDraft?.notes,
          'Menunggu kedatangan Relay Overload 3 Phase dari gudang mitra',
        );
      },
    );
  });

  group('Phase 13 Task 4 — Web-Parity Detail, Sticky Footer & Rework Detail', () {
    testWidgets(
      'SRV-2026-001 hides dev legacy wall & deprecated materials button and guards rescheduleProposed',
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

        expect(find.text('LEGACY WORKSPACE'), findsNothing);
        expect(find.text('Legacy Decision Workspace'), findsNothing);
        expect(find.text('Stasiun Material'), findsNothing);
        expect(find.text('Alat Uji & TTD'), findsNothing);
        expect(find.text('Kelola Sparepart & Material'), findsNothing);
        expect(
          find.byKey(const Key('worker_job_sticky_footer')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('worker_job_sticky_footer')),
            matching: find.text('Selesaikan Pengerjaan Fisik'),
          ),
          findsOneWidget,
        );

        // Check rescheduleProposed job shows waiting schedule status (never Mulai Perjalanan)
        final baseOrder = controller.findJobById('ord-w02')!;
        final rescheduleController = WorkerPortalController(
          initialOrders: [
            baseOrder.copyWith(
              subStatus: ServiceOrderSubStatus.rescheduleProposed,
            ),
          ],
        );
        addTearDown(rescheduleController.dispose);
        await tester.pumpWidget(
          buildHarness(jobId: 'ord-w02', controller: rescheduleController),
        );
        await tester.pumpAndSettle();
        expect(find.text('Mulai Perjalanan'), findsNothing);
        expect(find.text('Mulai Perjalanan (OTW)'), findsNothing);
        expect(find.text('Kelola Sparepart & Material'), findsNothing);
        expect(
          find.textContaining('Menunggu Konfirmasi Jadwal'),
          findsWidgets,
        );
      },
    );

    testWidgets(
      'Warranty Rework jobId (rwk-01) renders dedicated Rework detail & sticky CTA progression',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final controller = WorkerPortalController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(jobId: 'rwk-01', controller: controller),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('#CLM-WRK-01'), findsWidgets);
        expect(find.textContaining('Garansi Rp 0'), findsWidgets);
        expect(
          find.descendant(
            of: find.byKey(const Key('worker_job_sticky_footer')),
            matching: find.text('Terima Tugas Garansi'),
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('Terima Tugas Garansi'));
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();
        expect(controller.findReworkById('rwk-01')?.status, WorkerReworkStatus.accepted);
        expect(find.text('Berangkat ke Lokasi'), findsOneWidget);
      },
    );

    testWidgets(
      '360px + 1.3x textScaler Dark Mode renders WorkerJobDetailScreen (SRV-2026-001, ord-w12, rwk-01) & modals with zero overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final controller = WorkerPortalController();
        addTearDown(controller.dispose);

        for (final id in const ['rwk-01', 'SRV-2026-001', 'ord-w12']) {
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
        final cancelFollowUpBtn = find.text('Batal');
        await tester.ensureVisible(cancelFollowUpBtn);
        await tester.pumpAndSettle();
        await tester.tap(cancelFollowUpBtn);
        await tester.pumpAndSettle();
      },
    );
  });
}
