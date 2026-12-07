import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/data/mock/mock_worker_portal.dart';
import 'package:servio_mobile/features/chat/controllers/chat_controller.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_models.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_order_transitions.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_portal_controller.dart';
import 'package:servio_mobile/features/worker_portal/models/worker_portal_enums.dart';
import 'package:servio_mobile/features/worker_portal/models/worker_portal_models.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_jobs_screen.dart';
import 'package:servio_mobile/features/worker_portal/widgets/reject_assignment_sheet.dart';
import 'package:servio_mobile/features/worker_portal/widgets/worker_card_financial_snapshot.dart';
import 'package:servio_mobile/features/worker_portal/widgets/worker_service_order_card.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:servio_mobile/shared/widgets/servio_photo_preview_art.dart';
import 'package:servio_mobile/shared/widgets/status_badge.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  ServiceOrderModel baseOrder() =>
      MockWorkerPortal.createInitialWorkerOrders().first;

  group('Phase 8 Task 2 — WorkerServiceOrderCard & Financial Snapshot Parity', () {
    test('resolveSubStatusTone maps all 6 semantic StatusBadgeTone variants', () {
      final order = baseOrder();
      expect(
        WorkerServiceOrderCard.resolveSubStatusTone(
          order.copyWith(subStatus: ServiceOrderSubStatus.workerAccepted),
        ),
        StatusBadgeTone.primary,
      );
      expect(
        WorkerServiceOrderCard.resolveSubStatusTone(
          order.copyWith(subStatus: ServiceOrderSubStatus.completedNormal),
        ),
        StatusBadgeTone.success,
      );
      expect(
        WorkerServiceOrderCard.resolveSubStatusTone(
          order.copyWith(subStatus: ServiceOrderSubStatus.diagnosisPending),
        ),
        StatusBadgeTone.warning,
      );
      expect(
        WorkerServiceOrderCard.resolveSubStatusTone(
          order.copyWith(subStatus: ServiceOrderSubStatus.paymentOverdue),
        ),
        StatusBadgeTone.error,
      );
      expect(
        WorkerServiceOrderCard.resolveSubStatusTone(
          order.copyWith(subStatus: ServiceOrderSubStatus.assignedPending),
        ),
        StatusBadgeTone.info,
      );
      expect(
        WorkerServiceOrderCard.resolveSubStatusTone(
          order.copyWith(subStatus: ServiceOrderSubStatus.unassigned),
        ),
        StatusBadgeTone.neutral,
      );
    });

    testWidgets(
      'Renders Hari Ini tint, Jadwal Terlewat, GARANSI badge, category/mode, photo thumbnails + lightbox, and nextStepHint',
      (tester) async {
        final yesterdayIso = WorkerOrderTransitions.isoDateOffset(-1);
        final overdueOrder = ServiceOrderModel(
          id: 'ord-overdue',
          orderNumber: '#SRV-2026-901',
          mainStatus: ServiceOrderMainStatus.scheduled,
          subStatus: ServiceOrderSubStatus.workerAccepted,
          serviceId: 'srv-1',
          serviceTitle: 'Servis AC Komersial',
          providerId: 'prv-1',
          providerName: 'PT Sejuk Mandiri',
          customerName: 'Bapak Hendra',
          categoryName: 'Pendingin',
          subcategoryName: 'AC Cassette',
          serviceMode: 'WORKSHOP',
          serviceThumbnailLabel: 'AC Cassette',
          warrantyClaimId: 'CLM-882',
          scheduleIsoDate: yesterdayIso,
          assignmentStatus: 'ACCEPTED',
          workerName: 'Ahmad Teknisi',
          brand: 'Daikin 3 PK',
          issueDetails: 'Bocor pada pipa pembuangan',
          attachmentNames: const [
            'foto1.jpg',
            'foto2.jpg',
            'foto3.jpg',
            'foto4.jpg',
            'foto5.jpg',
          ],
          addressStreet: 'Jl. Sudirman No. 1',
          cityCode: 'JKT',
          cityLabel: 'Jakarta Pusat',
          scheduleMode: 'NANTI',
          scheduledDateLabel: 'Kemarin',
          scheduledTimeLabel: '10:00 WIB',
          surveyFee: 0,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: WorkerServiceOrderCard(
                  order: overdueOrder,
                  onOpenDetail: () {},
                  onAccept: () {},
                  onReject: () {},
                  onStartTrip: () {},
                  onArrive: () {},
                  onChatCustomer: () {},
                  onChatProvider: () {},
                ),
              ),
            ),
          ),
        );

        expect(find.text('Jadwal Terlewat'), findsOneWidget);
        expect(find.text('GARANSI #CLM-882'), findsOneWidget);
        expect(find.text('Pendingin / AC Cassette'), findsOneWidget);
        expect(find.text('Bengkel / Workshop'), findsOneWidget);
        expect(find.text('Pelanggan: Bapak Hendra'), findsOneWidget);
        expect(find.text('+2'), findsOneWidget);
        expect(find.text('Teknisi Bertugas'), findsNothing);
        expect(find.text('Gratis (Rp 0)'), findsOneWidget);
        expect(
          find.text(ServiceOrderSubStatus.workerAccepted.nextStepHint),
          findsOneWidget,
        );
        expect(find.byType(ServioPhotoPreviewArt), findsNWidgets(4));

        // Tap overflow +2 badge to open zoomable visual preview lightbox
        await tester.tap(find.text('+2'));
        await tester.pumpAndSettle();
        expect(find.text('Pratinjau Foto Keluhan'), findsOneWidget);
        expect(find.byType(InteractiveViewer), findsOneWidget);
        await tester.tap(find.text('Tutup'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'WorkerCardFinancialSnapshot covers cancelled/refund, diagnosisPending, executionPending, paymentOverdue, and diagnosis total',
      (tester) async {
        final seed = baseOrder();
        final orders = [
          MockWorkerPortal.createInitialWorkerOrders().firstWhere(
            (o) => o.id == 'ord-w12',
          ),
          seed.copyWith(
            subStatus: ServiceOrderSubStatus.diagnosisPending,
            mainStatus: ServiceOrderMainStatus.pendingPayment,
          ),
          seed.copyWith(
            subStatus: ServiceOrderSubStatus.executionPending,
            mainStatus: ServiceOrderMainStatus.pendingPayment,
            isSurveyPaid: true,
            diagnosis: const ServiceOrderDiagnosis(
              version: 1,
              findings: 'Ganti kapasitor',
              rootCause: 'Aus',
              damagePhotoLabels: [],
              workItems: [
                ServiceOrderWorkItem(
                  id: 'w1',
                  title: 'Jasa',
                  description: 'Servis',
                  price: 200000,
                ),
              ],
              spareparts: [],
            ),
          ),
          seed.copyWith(
            subStatus: ServiceOrderSubStatus.paymentOverdue,
            mainStatus: ServiceOrderMainStatus.pendingPayment,
            isSurveyPaid: false,
            diagnosis: const ServiceOrderDiagnosis(
              version: 1,
              findings: 'Ganti modul',
              rootCause: 'Rusak',
              damagePhotoLabels: [],
              workItems: [
                ServiceOrderWorkItem(
                  id: 'w2',
                  title: 'Jasa',
                  description: 'Servis',
                  price: 350000,
                ),
              ],
              spareparts: [],
            ),
          ),
          seed.copyWith(
            subStatus: ServiceOrderSubStatus.executing,
            mainStatus: ServiceOrderMainStatus.inProgress,
            diagnosis: const ServiceOrderDiagnosis(
              version: 1,
              findings: 'Isi freon',
              rootCause: 'Bocor',
              damagePhotoLabels: [],
              workItems: [
                ServiceOrderWorkItem(
                  id: 'w3',
                  title: 'Jasa',
                  description: 'Servis',
                  price: 250000,
                ),
              ],
              spareparts: [],
            ),
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: ListView(
                children: [
                  for (final o in orders) WorkerCardFinancialSnapshot(order: o),
                ],
              ),
            ),
          ),
        );

        expect(find.text('Ditolak Mitra Toko'), findsOneWidget);
        expect(find.text('Refund 100% S-Pay: Rp 50.000'), findsOneWidget);
        expect(find.text('Tagihan Diagnosis'), findsOneWidget);
        expect(find.text('Tagihan Pengerjaan'), findsOneWidget);
        expect(find.text('Rp 150.000'), findsOneWidget);
        expect(find.text('Pelunasan Terlambat'), findsOneWidget);
        expect(find.text('Rp 350.000'), findsOneWidget);
        expect(find.text('Total Rincian Biaya'), findsOneWidget);
        expect(find.text('Rp 250.000'), findsOneWidget);
      },
    );

    testWidgets(
      'WorkerCardFinancialSnapshot displays Penugasan Ditolak Teknisi (not Pesanan Dibatalkan or S-Pay refund) for non-cancelled worker rejection',
      (tester) async {
        final workerRejectedOrder = baseOrder().copyWith(
          mainStatus: ServiceOrderMainStatus.scheduled,
          subStatus: ServiceOrderSubStatus.unassigned,
          assignmentStatus: 'REJECTED',
          cancelReason: 'Jadwal bentrok dengan pekerjaan lain',
          refundAmountIdr: 50000,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: WorkerCardFinancialSnapshot(order: workerRejectedOrder),
            ),
          ),
        );

        expect(find.text('Penugasan Ditolak Teknisi'), findsOneWidget);
        expect(find.text('Pesanan Dibatalkan'), findsNothing);
        expect(find.textContaining('Refund 100% S-Pay'), findsNothing);
        expect(
          find.text('"Jadwal bentrok dengan pekerjaan lain"'),
          findsOneWidget,
        );
      },
    );
  });

  group('Phase 8 Task 2 — 5 Inline Card CTAs & Real Customer Chat Wiring', () {
    testWidgets(
      'WorkerJobsScreen wires all 5 new inline CTAs to sheets/transitions and passes real customerName to chat',
      (tester) async {
        final controller = WorkerPortalController();
        final chatController = ChatController.forWorker();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: WorkerJobsScreen(
                controller: controller,
                chatController: chatController,
                initialTab: WorkerJobTab.ongoing,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final jobScrollable = find.byType(Scrollable).last;

        // 1. Chat Pelanggan uses real customerName ('Ibu Rina Kartika' on ord-w04)
        await tester.scrollUntilVisible(
          find.text('Chat Pelanggan'),
          250,
          scrollable: jobScrollable,
        );
        final chatCustomerBtn = find.text('Chat Pelanggan').first;
        await tester.ensureVisible(chatCustomerBtn);
        await tester.pumpAndSettle();
        await tester.tap(chatCustomerBtn);
        await tester.pumpAndSettle();
        expect(find.text('Ibu Rina Kartika'), findsWidgets);
        Navigator.of(tester.element(find.text('Ibu Rina Kartika').first)).pop();
        await tester.pumpAndSettle();

        // 2. workerArrived (ord-w05) -> Mulai Pemeriksaan opens WorkerDiagnosisSheet
        final startDiagBtn = find.text('Mulai Pemeriksaan');
        await tester.scrollUntilVisible(
          startDiagBtn,
          250,
          scrollable: jobScrollable,
        );
        await tester.ensureVisible(startDiagBtn);
        await tester.pumpAndSettle();
        await tester.tap(startDiagBtn);
        await tester.pumpAndSettle();
        expect(find.text('Form Diagnosis & Rincian Biaya'), findsOneWidget);
        Navigator.of(
          tester.element(find.text('Form Diagnosis & Rincian Biaya')),
        ).pop();
        await tester.pumpAndSettle();

        // 3. waitingCustomerConsent (ord-w06) -> Persetujuan di Lokasi opens sheet & transitions
        final consentBtn = find.text('Persetujuan di Lokasi');
        await tester.scrollUntilVisible(
          consentBtn,
          250,
          scrollable: jobScrollable,
        );
        await tester.ensureVisible(consentBtn);
        await tester.pumpAndSettle();
        await tester.tap(consentBtn);
        await tester.pumpAndSettle();
        expect(find.text('Catat Persetujuan di Lokasi'), findsOneWidget);
        await tester.tap(find.byType(CheckboxListTile));
        await tester.pumpAndSettle();
        final submitConsentBtn = find.text('Catat & Mulai Pengerjaan');
        await tester.ensureVisible(submitConsentBtn);
        await tester.pumpAndSettle();
        await tester.tap(submitConsentBtn);
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();
        expect(
          controller.findJobById('ord-w06')?.subStatus,
          ServiceOrderSubStatus.executing,
        );

        // 4. priceApproved (ord-w07) -> Lanjutkan Pengerjaan starts execution
        final startExecBtn = find.text('Lanjutkan Pengerjaan');
        await tester.scrollUntilVisible(
          startExecBtn,
          250,
          scrollable: jobScrollable,
        );
        await tester.ensureVisible(startExecBtn);
        await tester.pumpAndSettle();
        await tester.tap(startExecBtn);
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();
        expect(
          controller.findJobById('ord-w07')?.subStatus,
          ServiceOrderSubStatus.executing,
        );

        // 5. executing (ord-w08) -> Selesai Pengerjaan opens WorkerFinishWorkSheet
        if (find.text('Selesai Pengerjaan').evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            find.text('Selesai Pengerjaan'),
            250,
            scrollable: jobScrollable,
          );
        }
        final finishWorkBtn = find.text('Selesai Pengerjaan').first;
        await tester.ensureVisible(finishWorkBtn);
        await tester.pumpAndSettle();
        await tester.tap(finishWorkBtn);
        await tester.pumpAndSettle();
        expect(find.text('Selesaikan Pengerjaan Fisik'), findsOneWidget);
        Navigator.of(
          tester.element(find.text('Selesaikan Pengerjaan Fisik')),
        ).pop();
        await tester.pumpAndSettle();

        // 6. waitingWorkerCloseVisit (ord-w09 already in Berlangsung tab) -> Akhiri Kunjungan
        await tester.enterText(
          find.byKey(const Key('worker_jobs_search_field')),
          'SRV-2026-209',
        );
        await tester.pumpAndSettle();

        final closeVisitBtn = find.text('Akhiri Kunjungan');
        await tester.ensureVisible(closeVisitBtn);
        await tester.pumpAndSettle();
        await tester.tap(closeVisitBtn);
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();
        expect(
          controller.findJobById('ord-w09')?.subStatus,
          ServiceOrderSubStatus.awaitingCustomerConfirmation,
        );
      },
    );
  });

  group('Phase 8 Task 2 — RejectAssignmentSheet Parity & 360px Dark Mode', () {
    testWidgets(
      'RejectAssignmentSheet displays serviceTitle, SLA pill, warning callout, 5 Web presets, and Kembali cancel button',
      (tester) async {
        String? result = 'UNSET';

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      result = await RejectAssignmentSheet.show(
                        context,
                        orderNumber: '#SRV-2026-201',
                        serviceTitle: 'Perbaikan AC Tidak Dingin',
                        responseDeadlineLabel: '14:00 WIB (SLA 30m)',
                        assignedAtLabel: '13:30 WIB',
                      );
                    },
                    child: const Text('Open Reject'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Reject'));
        await tester.pumpAndSettle();

        expect(
          find.text('#SRV-2026-201 · Perbaikan AC Tidak Dingin'),
          findsOneWidget,
        );
        expect(
          find.text('Batas Respon SLA: 14:00 WIB (SLA 30m)'),
          findsOneWidget,
        );
        expect(
          find.text(
            'Perhatian Teknisi: Penolakan tugas akan mengembalikan pesanan ke antrean Provider untuk penugasan ulang ke teknisi lain. Pelanggan tidak perlu melakukan pemesanan ulang.',
          ),
          findsOneWidget,
        );
        for (final preset in WorkerFormPresets.rejectReasons) {
          expect(find.text(preset), findsOneWidget);
        }

        // Kembali cancels cleanly with null
        await tester.drag(
          find.byType(SingleChildScrollView).last,
          const Offset(0, -300),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Kembali'));
        await tester.pumpAndSettle();
        expect(result, isNull);
      },
    );

    testWidgets(
      'Card, RejectSheet & WorkerJobsScreen render with zero overflow at 360px + 1.3x textScaler in Dark Mode',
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
              body: WorkerJobsScreen(
                controller: controller,
                initialTab: WorkerJobTab.ongoing,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Open Reject sheet via Incoming tab at 360px + 1.3x Dark Mode
        await tester.tap(find.textContaining('Tugas Masuk ('));
        await tester.pumpAndSettle();
        final rejectBtn = find.text('Tolak');
        await tester.scrollUntilVisible(
          rejectBtn,
          300,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        await tester.tap(rejectBtn);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
