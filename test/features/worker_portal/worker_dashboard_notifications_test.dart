import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_notification_controller.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_portal_controller.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_dashboard_screen.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_notifications_screen.dart';
import 'package:servio_mobile/features/worker_portal/services/worker_identity_api_service.dart';
import 'package:servio_mobile/features/worker_portal/services/worker_location_sync_helper.dart';
import 'package:servio_mobile/features/worker_portal/widgets/worker_checkin_attendance_card.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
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

  testWidgets(
    'WorkerCheckinAttendanceCard shows non-blocking reminder, handles GPS denial, submits GPS check-in & shows punctuality recap',
    (tester) async {
      var perm = LocationPermission.denied;
      final mockClient = MockClient((req) async {
        if (req.method == 'POST' && req.url.path.endsWith('/worker/check-in')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'checkin': {
                  'id': 'chk-ui-1',
                  'organization_id': 'org-1',
                  'membership_id': 'mem-1',
                  'worker_user_id': 'wrk-1',
                  'work_date': '2026-12-11',
                  'checked_in_at': '2026-12-11T08:15:00+07:00',
                  'expected_time': '08:30',
                  'grace_minutes': 15,
                  'status': 'ON_TIME',
                  'late_minutes': 0,
                  'latitude': -6.2615,
                  'longitude': 106.8106,
                  'accuracy_m': 8,
                  'location_label': 'Workshop Kemang Selatan',
                },
                'summary': {
                  'total_days': 12,
                  'on_time_count': 11,
                  'late_count': 1,
                  'punctuality_rate_percent': 92,
                },
              },
            }),
            201,
          );
        }
        return http.Response(jsonEncode({'success': true, 'data': {}}), 200);
      });

      final apiClient = ApiClient(
        httpClient: mockClient,
        tokenStorage: TokenStorage(),
      );
      final locationHelper = WorkerLocationSyncHelper(
        isLocationServiceEnabled: () async => true,
        checkPermission: () async => perm,
        requestPermission: () async => perm,
        fetchCurrentSample: () async => WorkerGpsSample(
          latitude: -6.2615,
          longitude: 106.8106,
          accuracyMeters: 8,
          timestamp: DateTime.utc(2026, 12, 11, 1, 15),
        ),
      );
      final controller = WorkerPortalController(
        workerIdentityApi: WorkerIdentityApiService(
          client: apiClient,
          baseUrl: 'http://127.0.0.1:8001/api/v1',
        ),
        locationHelper: locationHelper,
        canUseRemote: () => true,
        organizationNameProvider: () => 'PT Sejuk Mandiri Jaya',
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: ListenableBuilder(
                listenable: controller,
                builder: (_, _) =>
                    WorkerCheckinAttendanceCard(controller: controller),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Belum Check-In Hari Ini'), findsOneWidget);
      expect(find.textContaining('Jam Wajib: 08:30 WIB'), findsOneWidget);
      expect(find.textContaining('PT Sejuk Mandiri Jaya'), findsOneWidget);

      // Denied permission -> non-blocking error toast without check-in
      final checkInInkWell = find.descendant(
        of: find.byKey(const Key('worker_checkin_gps_btn')),
        matching: find.byType(InkWell),
      );
      await tester.tap(checkInInkWell);
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();
      expect(controller.isCheckedIn, isFalse);

      // Granted permission -> check-in succeeds & renders recap
      perm = LocationPermission.whileInUse;
      await tester.tap(checkInInkWell);
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();

      expect(controller.isCheckedIn, isTrue);
      final completedBanner = find.byKey(
        const Key('worker_checkin_completed_banner'),
      );
      expect(completedBanner, findsOneWidget);
      expect(
        find.descendant(
          of: completedBanner,
          matching: find.text('Workshop Kemang Selatan'),
        ),
        findsOneWidget,
      );
      expect(find.text('92%'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('11'), findsOneWidget);
      expect(find.text('2026-12-11'), findsOneWidget);
    },
  );
}

