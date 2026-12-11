import 'package:flutter_test/flutter_test.dart';
import 'package:servio_mobile/features/chat/controllers/chat_controller.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_models.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_notification_controller.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_portal_controller.dart';
import 'package:servio_mobile/features/worker_portal/models/worker_portal_enums.dart';

void main() {
  test('WorkerPortalController handles 05B Worker transitions, guards, and customerOwn Rp0 rule', () {
    final controller = WorkerPortalController();

    expect(controller.ongoingOrders, isNotEmpty);
    expect(controller.jobsForTab(WorkerJobTab.incoming).length, 1);
    expect(controller.jobsForTab(WorkerJobTab.scheduled).length, 1);

    // Future scheduled job can start OTW on Hari-H parity.
    final futureTripController = WorkerPortalController();
    final futureOtw = futureTripController.startTrip('ord-w03');
    expect(futureOtw?.subStatus, ServiceOrderSubStatus.workerOtw);

    // Reject requires non-empty reason; valid rejection moves to history.
    expect(
      () => controller.rejectAssignment('ord-w01', reason: '   '),
      throwsArgumentError,
    );

    // Happy-path 05B Worker lifecycle on ord-w01:
    final accepted = controller.acceptAssignment('ord-w01');
    expect(accepted?.subStatus, ServiceOrderSubStatus.workerAccepted);

    final otw = controller.startTrip('ord-w01');
    expect(otw?.subStatus, ServiceOrderSubStatus.workerOtw);
    expect(otw?.trackingActive, isTrue);

    final arrived = controller.arriveAtLocation('ord-w01');
    expect(arrived?.subStatus, ServiceOrderSubStatus.workerArrived);

    final diagnosed = controller.submitDiagnosis(
      'ord-w01',
      findings: 'Kapasitor lemah dan freon kurang',
      workItems: const [
        ServiceOrderWorkItem(
          id: 'w1',
          title: 'Ganti Kapasitor & Isi Freon',
          description: 'Kerja standar',
          price: 150000,
        ),
      ],
      spareparts: const [
        ServiceOrderSparepartItem(
          id: 's1',
          name: 'Kapasitor Milik Pelanggan',
          sku: 'CUS-CAP',
          quantity: 1,
          baseUnitPrice: 90000,
          source: SparepartSource.customerOwn,
        ),
      ],
      inPersonApproved: false,
    );
    expect(diagnosed?.subStatus, ServiceOrderSubStatus.waitingCustomerConsent);
    expect(diagnosed?.diagnosis?.spareparts.first.effectiveUnitPrice, 0);

    final consented = controller.recordInPersonConsent(
      'ord-w01',
      notes: 'Pelanggan setuju di tempat',
    );
    expect(consented?.subStatus, ServiceOrderSubStatus.executing);

    // Finish requires >= 1 before photo, >= 1 after photo, summary & testResults.
    expect(
      () => controller.finishExecution(
        'ord-w01',
        beforePhotos: const [],
        afterPhotos: const ['after.jpg'],
        workSummary: 'Selesai',
        testResults: 'Suhu 13C',
      ),
      throwsArgumentError,
    );

    final finished = controller.finishExecution(
      'ord-w01',
      beforePhotos: const ['before.jpg'],
      afterPhotos: const ['after.jpg'],
      workSummary: 'Kapasitor diganti dan unit diuji normal',
      testResults: 'Tekanan 140 PSI, suhu 13.5 C',
    );
    expect(
      finished?.subStatus,
      ServiceOrderSubStatus.executionPending,
    );

    // Pre-paid executing job ord-w08 transitions straight to waitingWorkerCloseVisit then awaitingCustomerConfirmation.
    final finishedPaid = controller.finishExecution(
      'ord-w08',
      beforePhotos: const ['before.jpg'],
      afterPhotos: const ['after.jpg'],
      workSummary: 'Flaring pipa dan pengisian freon selesai',
      testResults: '145 PSI, 13.4 C',
    );
    expect(
      finishedPaid?.subStatus,
      ServiceOrderSubStatus.waitingWorkerCloseVisit,
    );
    final closedW08 = controller.closeVisit('ord-w08');
    expect(
      closedW08?.subStatus,
      ServiceOrderSubStatus.awaitingCustomerConfirmation,
    );

    // Close already paid waitingWorkerCloseVisit job ord-w09.
    final closedW09 = controller.closeVisit('ord-w09');
    expect(
      closedW09?.subStatus,
      ServiceOrderSubStatus.awaitingCustomerConfirmation,
    );

    // Report payment issue requires >= 5 chars description.
    expect(
      () => controller.reportPaymentIssue(
        'ord-w10',
        issueKind: 'Kendala Pembayaran di Lokasi',
        description: 'abc',
      ),
      throwsArgumentError,
    );
    final issueReported = controller.reportPaymentIssue(
      'ord-w10',
      issueKind: 'Kendala Pembayaran di Lokasi',
      description: 'QRIS gangguan di lokasi, perlu tindak lanjut admin',
    );
    expect(
      issueReported?.subStatus,
      ServiceOrderSubStatus.awaitingCustomerConfirmation,
    );
  });

  test('WorkerPortalController handles rework, GPS, notifications & Worker chat', () {
    final controller = WorkerPortalController();

    expect(controller.advanceRework('rwk-01')?.status, WorkerReworkStatus.accepted);
    expect(controller.advanceRework('rwk-01')?.status, WorkerReworkStatus.otw);
    expect(controller.advanceRework('rwk-01')?.status, WorkerReworkStatus.inProgress);
    final completedRework = controller.completeRework(
      'rwk-01',
      completionPhoto: 'rework_ac_normal_13c.jpg',
      completionNote: 'Flare dikencangkan & freon aman 145 PSI.',
    );
    expect(completedRework?.status, WorkerReworkStatus.done);

    controller.toggleGpsTracking();
    expect(controller.gpsTelemetry.isActive, isFalse);
    controller.toggleGpsTracking();
    expect(controller.gpsTelemetry.isActive, isTrue);

    final notifs = WorkerNotificationController();
    expect(notifs.unreadCount, 2);
    notifs.markAllRead();
    expect(notifs.unreadCount, 0);

    final workerChat = ChatController.forWorker();
    expect(workerChat.conversations.length, greaterThanOrEqualTo(3));
    expect(workerChat.totalUnreadCount, 2);
  });
}
