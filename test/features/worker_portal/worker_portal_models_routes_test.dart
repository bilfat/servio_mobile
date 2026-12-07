import 'package:flutter_test/flutter_test.dart';
import 'package:servio_mobile/core/router/route_guards.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/data/mock/mock_worker_portal.dart';
import 'package:servio_mobile/data/mock/mock_worker_sop_guide.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/worker_portal/models/worker_portal_enums.dart';

void main() {
  test('Worker routes build sub-paths, control bottom bar visibility, and enforce role guards', () {
    expect(RouteNames.workerNotifications, '/worker/notifications');
    expect(
      RouteNames.workerJobMaterials('ord-w04'),
      '/worker/jobs/ord-w04/materials',
    );
    expect(RouteNames.workerJobProof('ord-w04'), '/worker/jobs/ord-w04/proof');

    expect(RouteNames.showsBottomBar(RouteNames.customerHome), isTrue);
    expect(RouteNames.showsBottomBar(RouteNames.workerDashboard), isFalse);
    expect(RouteNames.showsBottomBar(RouteNames.workerJobs), isFalse);
    expect(RouteNames.showsBottomBar(RouteNames.workerChat), isFalse);
    expect(RouteNames.showsBottomBar(RouteNames.workerProfile), isFalse);

    expect(RouteNames.showsBottomBar(RouteNames.workerGuide), isFalse);
    expect(RouteNames.showsBottomBar(RouteNames.workerNotifications), isFalse);
    expect(RouteNames.showsBottomBar(RouteNames.workerJobDetail('ord-w04')), isFalse);
    expect(
      RouteNames.showsBottomBar(RouteNames.workerJobMaterials('ord-w04')),
      isFalse,
    );
    expect(
      RouteNames.showsBottomBar(RouteNames.workerJobProof('ord-w04')),
      isFalse,
    );

    for (final protected in [
      RouteNames.workerNotifications,
      RouteNames.workerGuide,
      RouteNames.workerJobDetail('ord-w04'),
      RouteNames.workerJobMaterials('ord-w04'),
      RouteNames.workerJobProof('ord-w04'),
    ]) {
      expect(
        RouteGuards.resolveRedirect(
          targetRoute: protected,
          role: ServioRole.guest,
        ),
        RouteNames.login,
      );
      expect(
        RouteGuards.resolveRedirect(
          targetRoute: protected,
          role: ServioRole.customer,
        ),
        RouteNames.customerHome,
      );
      expect(
        RouteGuards.resolveRedirect(
          targetRoute: protected,
          role: ServioRole.worker,
        ),
        isNull,
      );
    }
  });

  test('MockWorkerPortal and MockWorkerSopGuide provide complete Worker Phase 6 seeds', () {
    final orders = MockWorkerPortal.createInitialWorkerOrders();
    final reworks = MockWorkerPortal.createInitialReworkJobs();
    final checklist = MockWorkerPortal.createInitialK3Checklist();
    final notifs = MockWorkerPortal.createInitialNotifications();
    final competencies = MockWorkerPortal.createInitialCompetencies();
    final conversations = MockWorkerPortal.createWorkerChatConversations();
    final steps = MockWorkerSopGuide.sopSteps;

    expect(orders.length, greaterThanOrEqualTo(10));
    expect(reworks.length, greaterThanOrEqualTo(2));
    expect(reworks.first.status, WorkerReworkStatus.assigned);
    expect(checklist.length, 6);
    expect(notifs.length, greaterThanOrEqualTo(4));
    expect(competencies, isNotEmpty);
    expect(conversations.length, greaterThanOrEqualTo(3));
    expect(steps.length, 8);
    expect(MockWorkerSopGuide.workerRights.length, 10);
    expect(MockWorkerSopGuide.workerProhibitions.length, 10);
    expect(MockWorkerSopGuide.postServiceCards.length, 4);
  });
}

