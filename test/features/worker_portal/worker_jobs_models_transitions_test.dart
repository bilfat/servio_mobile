import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:servio_mobile/app.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/data/mock/mock_service_orders.dart';
import 'package:servio_mobile/data/mock/mock_worker_portal.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_models.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_order_transitions.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_portal_controller.dart';
import 'package:servio_mobile/features/worker_portal/models/worker_portal_enums.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_jobs_screen.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  group('Phase 8 Task 1 — Models & Seeds', () {
    test(
      'ServiceOrderModel, sub-models & seeds support all Worker Phase 8 fields backward-compatibly',
      () {
        const work = ServiceOrderWorkItem(
          id: 'w1',
          title: 'Flaring Pipa',
          description: 'Uji tekan nitrogen',
          price: 120000,
          quantity: 2,
        );
        expect(work.lineTotal, 240000);
        expect(work.copyWith(quantity: 3).lineTotal, 360000);

        const part = ServiceOrderSparepartItem(
          id: 'p1',
          name: 'Kapasitor 35uF',
          sku: 'CAP-35',
          quantity: 1,
          baseUnitPrice: 85000,
          source: SparepartSource.provider,
          specification: '450VAC Heavy Duty',
        );
        expect(
          part.copyWith(specification: '450VAC Original').specification,
          '450VAC Original',
        );

        const diag = ServiceOrderDiagnosis(
          version: 1,
          findings: 'Kapasitor lemah',
          rootCause: 'Tegangan tidak stabil',
          recommendedActions: ['Ganti kapasitor 35uF'],
          damagePhotoLabels: ['cap_rusak.jpg'],
          workItems: [work],
          spareparts: [part],
          workerName: 'Ahmad Teknisi',
        );
        expect(diag.workerName, 'Ahmad Teknisi');
        expect(diag.workSubtotal, 240000);

        const proof = ServiceOrderProof(
          summary: 'Selesai diuji',
          testedParameters: [],
          beforeLabels: ['b1.jpg'],
          afterLabels: ['a1.jpg'],
          sopChecked: ['Uji 15 menit'],
          status: ProofReviewStatus.verified,
          usedSpareparts: [part],
          customerSignedName: 'Ibu Rina',
          benchmarkTable: ['Suhu < 18C'],
        );
        expect(proof.usedSpareparts.length, 1);
        expect(proof.customerSignedName, 'Ibu Rina');
        expect(proof.benchmarkTable.first, 'Suhu < 18C');

        final customerSeeds = MockServiceOrders.createInitialOrders();
        final workerSeeds = MockWorkerPortal.createInitialWorkerOrders();

        expect(
          customerSeeds.any(
            (o) =>
                o.mainStatus == ServiceOrderMainStatus.cancelled &&
                o.refundAmountIdr != null &&
                o.followUpDraft != null &&
                o.symptoms.isNotEmpty,
          ),
          isTrue,
        );
        expect(
          workerSeeds.any(
            (o) =>
                o.assignmentStatus == 'REJECTED' &&
                o.refundAmountIdr != null &&
                o.followUpDraft != null &&
                o.symptoms.isNotEmpty,
          ),
          isTrue,
        );
      },
    );
  });

  group('Phase 8 Task 1 — Transitions & Controller', () {
    test(
      'ISO YYYY-MM-DD schedule helpers classify today, overdue, and future dates with fallback',
      () {
        final refNow = DateTime.utc(2026, 12, 6, 5, 0); // 12:00 WIB 2026-12-06
        final base = MockWorkerPortal.createInitialWorkerOrders().first;

        final todayOrder = base.copyWith(scheduleIsoDate: '2026-12-06');
        final overdueOrder = base.copyWith(scheduleIsoDate: '2026-12-05');
        final futureOrder = base.copyWith(scheduleIsoDate: '2026-12-08');
        final fallbackToday = ServiceOrderModel(
          id: 'f1',
          orderNumber: '#F1',
          mainStatus: ServiceOrderMainStatus.scheduled,
          subStatus: ServiceOrderSubStatus.workerAccepted,
          serviceId: 'srv-1',
          serviceTitle: 'Servis',
          providerId: 'prv-1',
          providerName: 'Mitra',
          brand: 'Daikin',
          issueDetails: 'Keluhan',
          addressStreet: 'Jl. Test',
          cityCode: 'JKT',
          cityLabel: 'Jakarta',
          scheduleMode: 'NANTI',
          scheduledDateLabel: 'Hari ini',
          scheduledTimeLabel: '10:00 WIB',
          surveyFee: 0,
        );

        expect(WorkerOrderTransitions.parseScheduleDate('invalid'), isNull);
        expect(
          WorkerOrderTransitions.parseScheduleDate('2026-12-06T09:00:00Z'),
          DateTime(2026, 12, 6),
        );
        expect(
          WorkerOrderTransitions.isTodaySchedule(todayOrder, now: refNow),
          isTrue,
        );
        expect(
          WorkerOrderTransitions.isOverdueSchedule(overdueOrder, now: refNow),
          isTrue,
        );
        expect(
          WorkerOrderTransitions.isFutureSchedule(futureOrder, now: refNow),
          isTrue,
        );
        expect(
          WorkerOrderTransitions.isTodaySchedule(fallbackToday, now: refNow),
          isTrue,
        );
      },
    );

    test(
      'rejectAssignment keeps customer order alive (non-cancelled), records REJECTED in history, and startTrip allows future Hari-H',
      () {
        final controller = WorkerPortalController();

        final rejected = controller.rejectAssignment(
          'ord-w01',
          reason: 'Jadwal bentrok dengan pekerjaan lain',
        );
        expect(rejected, isNotNull);
        expect(rejected!.mainStatus, ServiceOrderMainStatus.scheduled);
        expect(rejected.subStatus, ServiceOrderSubStatus.unassigned);
        expect(rejected.assignmentStatus, 'REJECTED');
        expect(
          controller
              .jobsForTab(WorkerJobTab.history)
              .any((o) => o.id == 'ord-w01'),
          isTrue,
        );
        expect(
          controller
              .jobsForTab(WorkerJobTab.incoming)
              .any((o) => o.id == 'ord-w01'),
          isFalse,
        );

        final futureAccepted = controller.findJobById('ord-w03')!;
        expect(WorkerOrderTransitions.isFutureSchedule(futureAccepted), isTrue);
        final startedFuture = controller.startTrip('ord-w03');
        expect(startedFuture?.subStatus, ServiceOrderSubStatus.workerOtw);
      },
    );

    test(
      'refreshJobs, checkIn, and emergency SOS helpers update state cleanly',
      () async {
        final controller = WorkerPortalController();
        var notifyCount = 0;
        controller.addListener(() => notifyCount++);

        await controller.refreshJobs();
        expect(notifyCount, 1);
        expect(controller.lastSyncLabel, contains('WIB'));

        controller.checkIn(locationLabel: 'Cipete Selatan');
        expect(controller.isCheckedIn, isTrue);
        expect(controller.lastCheckInLabel, contains('Cipete Selatan'));

        controller.triggerEmergencySos(note: 'Korsleting panel tegangan tinggi');
        expect(controller.sosActive, isTrue);
        expect(controller.sosNotes, 'Korsleting panel tegangan tinggi');

        controller.clearEmergencySos();
        expect(controller.sosActive, isFalse);
      },
    );

    test(
      'keeps waitingWorkerCloseVisit/unpaid in ongoing, isolates materialsForJob, syncs online/available, and resolves rwk-01 notification',
      () {
        final controller = WorkerPortalController();

        // ord-w09 (waitingWorkerCloseVisit) must stay in Berlangsung until visit is closed
        expect(
          controller
              .jobsForTab(WorkerJobTab.ongoing)
              .any((o) => o.id == 'ord-w09'),
          isTrue,
        );
        expect(
          controller
              .jobsForTab(WorkerJobTab.completed)
              .any((o) => o.id == 'ord-w09'),
          isFalse,
        );

        // materialsForJob must not bleed SRV-2026-001 items into ord-w01
        expect(controller.materialsForJob('ord-w01'), isEmpty);
        expect(controller.materialsForJob('SRV-2026-001'), isNotEmpty);

        // Readiness & availability stay unified
        controller.toggleReadiness();
        expect(controller.isOnline, isFalse);
        expect(controller.isAvailable, isFalse);
        controller.toggleAvailability();
        expect(controller.isOnline, isTrue);
        expect(controller.isAvailable, isTrue);

        // Warranty rework lookup & notification routing
        expect(controller.findReworkById('rwk-01'), isNotNull);
        final reworkNotif = MockWorkerPortal.createInitialNotifications()
            .firstWhere((n) => n.id == 'wnot-03');
        expect(reworkNotif.targetJobId, 'rwk-01');
        expect(WorkerReworkStatus.otw.labelId, 'Menuju Lokasi');
        expect(
          WorkerNotificationCategory.warrantyRework.labelId,
          'Perbaikan Garansi',
        );
      },
    );
  });

  group('Phase 8 Task 1 — WorkerJobsScreen & ?tab= Routing', () {
    testWidgets(
      'WorkerJobsScreen renders LIVE header, Sinkron button, Profil shortcut, expanded search + Reset Pencarian, and auto-switches tabs',
      (tester) async {
        final controller = WorkerPortalController();
        String? lastPushedRoute;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            onGenerateRoute: (settings) {
              lastPushedRoute = settings.name;
              return MaterialPageRoute<void>(
                builder: (_) => const Scaffold(body: Text('Profile Target')),
              );
            },
            home: Scaffold(body: WorkerJobsScreen(controller: controller)),
          ),
        );

        expect(find.text('Tugas Kerja Teknisi'), findsOneWidget);
        expect(find.text('LIVE'), findsOneWidget);
        expect(find.text('Sinkron'), findsOneWidget);
        expect(find.text('Profil Teknisi'), findsOneWidget);
        expect(find.textContaining('Batal & Ditolak ('), findsOneWidget);

        // Tap Sinkron button -> refreshes controller & shows toast
        await tester.tap(find.byKey(const Key('worker_jobs_sync_button')));
        await tester.pumpAndSettle();
        expect(
          find.text('Data penugasan dan garansi berhasil disinkronkan.'),
          findsOneWidget,
        );
        FloatingToast.dismiss();
        await tester.pumpAndSettle();

        // Advance rework rwk-01 -> accepted -> counts in Siap Jadwal (2 regular + 1 rework = 3)
        final acceptReworkBtn = find.text('Terima Tugas Garansi');
        await tester.ensureVisible(acceptReworkBtn);
        await tester.pumpAndSettle();
        await tester.tap(acceptReworkBtn);
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();
        expect(find.text('3'), findsWidgets);

        // Search by customer name & reset via EmptyStateView CTA
        await tester.enterText(
          find.byKey(const Key('worker_jobs_search_field')),
          'Dewi Lestari',
        );
        await tester.pumpAndSettle();
        expect(find.text('#SRV-2026-201'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('worker_jobs_search_field')),
          'tidak-ada-sama-sekali',
        );
        await tester.pumpAndSettle();
        expect(find.text('Reset Pencarian'), findsOneWidget);
        await tester.tap(find.text('Reset Pencarian'));
        await tester.pumpAndSettle();
        expect(find.text('#SRV-2026-201'), findsOneWidget);

        // Accept ord-w01 -> auto-switches to Hari Ini tab
        final acceptBtn = find.text('Terima Tugas');
        await tester.ensureVisible(acceptBtn);
        await tester.pumpAndSettle();
        await tester.tap(acceptBtn);
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();
        expect(find.text('#SRV-2026-201'), findsOneWidget);

        // Start Trip on ord-w01 -> auto-switches to Berlangsung tab
        final startTripBtn = find.text('Mulai Perjalanan (OTW)').first;
        await tester.ensureVisible(startTripBtn);
        await tester.pumpAndSettle();
        await tester.tap(startTripBtn);
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();
        expect(find.text('#SRV-2026-201'), findsOneWidget);

        // Tap Profil Teknisi shortcut
        await tester.tap(find.byKey(const Key('worker_jobs_profile_button')));
        await tester.pumpAndSettle();
        expect(lastPushedRoute, RouteNames.workerProfile);
      },
    );

    testWidgets(
      'App router wires /worker/jobs?tab=TERJADWAL & ?tab=RIWAYAT into WorkerJobsScreen initialTab',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final session = AppSessionController();
        await session.markOnboardingSeen();
        await session.loginDemoRole(ServioRole.worker);

        await tester.pumpWidget(ServioApp(sessionController: session));
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();

        final navigator = tester.state<NavigatorState>(find.byType(Navigator));
        navigator.pushNamed('${RouteNames.workerJobs}?tab=TERJADWAL');
        await tester.pumpAndSettle();

        expect(find.text('#SRV-2026-203'), findsOneWidget);

        navigator.pushNamed('${RouteNames.workerJobs}?tab=RIWAYAT');
        await tester.pumpAndSettle();

        expect(find.text('#SRV-2026-212'), findsOneWidget);
      },
    );

    testWidgets(
      'WorkerJobsScreen renders cleanly at 360px + 1.3x Dark Mode with zero overflow',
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
  });
}
