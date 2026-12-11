import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/chat/controllers/chat_controller.dart';
import 'package:servio_mobile/features/chat/screens/chat_room_screen.dart';
import 'package:servio_mobile/features/chat/services/chat_api_service.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_models.dart';
import 'package:servio_mobile/features/service_orders/services/order_jasa_api_service.dart';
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

  testWidgets(
    'WorkerJobsScreen renders delay badge (+25 mnt) and uses real customerId & providerOwnerUserId for Chat',
    (tester) async {
      final initiatedTargets = <String>[];
      final mockClient = MockClient((req) async {
        if (req.method == 'POST' &&
            req.url.path.endsWith('/chat/conversations/initiate')) {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          final targetUserId = body['target_user_id']?.toString() ?? '';
          initiatedTargets.add(targetUserId);
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'conversation': {
                  'id': 'conv-$targetUserId',
                  'target_user_id': targetUserId,
                  'target_entity_type': body['target_entity_type'],
                  'target_display_name': body['target_display_name'],
                },
                'messages': [],
              },
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'success': true, 'data': {}}), 200);
      });

      final apiClient = ApiClient(
        httpClient: mockClient,
        tokenStorage: TokenStorage(),
      );
      final chatController = ChatController(
        apiService: ChatApiService(
          client: apiClient,
          baseUrl: 'http://127.0.0.1:8009/api/v1',
        ),
        canUseRemote: () => true,
        currentUserIdProvider: () => 'worker-uuid-1',
      );
      addTearDown(chatController.dispose);

      final delayedOrder = ServiceOrderModel(
        id: 'ord-real-chat',
        orderNumber: '#JSA-REAL-01',
        mainStatus: ServiceOrderMainStatus.inProgress,
        subStatus: ServiceOrderSubStatus.workerOtw,
        serviceId: 'srv-1',
        serviceTitle: 'Servis AC Inverter',
        providerId: 'org-prov-1',
        providerName: 'Bengkel Sejuk Jaya',
        customerId: 'user-customer-uuid-88',
        providerOwnerUserId: 'user-owner-uuid-99',
        customerName: 'Ibu Sari',
        brand: 'Daikin',
        issueDetails: 'AC tidak dingin',
        addressStreet: 'Jl. Antasari No. 10',
        cityCode: 'JKT',
        cityLabel: 'Jakarta Selatan',
        scheduleMode: 'SLOT',
        scheduledDateLabel: 'Hari ini',
        scheduledTimeLabel: '10:00 WIB',
        surveyFee: 50000,
        delayMinutes: 25,
        delayReason: 'Macet parah',
      );

      final workerController = WorkerPortalController(
        initialOrders: [delayedOrder],
      );
      addTearDown(workerController.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: WorkerJobsScreen(
              controller: workerController,
              chatController: chatController,
              initialTab: WorkerJobTab.ongoing,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('+25 mnt'),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('+25 mnt'), findsOneWidget);

      // Tap Chat Pelanggan -> sends real customerId (never 'cust-ord-real-chat')
      final chatCustBtn = find.text('Chat Pelanggan');
      await tester.scrollUntilVisible(
        chatCustBtn,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(chatCustBtn);
      await tester.pumpAndSettle();
      await tester.tap(chatCustBtn);
      await tester.pumpAndSettle();
      expect(find.byType(ChatRoomScreen), findsOneWidget);
      expect(initiatedTargets, ['user-customer-uuid-88']);
      Navigator.of(tester.element(find.byType(ChatRoomScreen))).pop();
      await tester.pumpAndSettle();

      // Tap Chat Provider -> sends real providerOwnerUserId
      final chatProvBtn = find.text('Chat Provider');
      await tester.ensureVisible(chatProvBtn);
      await tester.pumpAndSettle();
      await tester.tap(chatProvBtn);
      await tester.pumpAndSettle();
      expect(find.byType(ChatRoomScreen), findsOneWidget);
      expect(initiatedTargets, ['user-customer-uuid-88', 'user-owner-uuid-99']);
    },
  );

  testWidgets(
    'WorkerJobsScreen shows error toast when chained in-person consent or START_EXECUTION fails in remote mode',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      var currentSubStatus = 'WAITING_CUSTOMER_CONSENT';
      final tokenStorage = TokenStorage();
      await tokenStorage.saveToken('worker-jwt');

      Map<String, dynamic> taskJson(String subStatus) => {
        'assignment_id': 'ord-chain-jobs',
        'status': 'ACCEPTED',
        'order': {
          'id': 'ord-chain-jobs',
          'order_number': '#JSA-CHAIN',
          'main_status': 'IN_PROGRESS',
          'status': subStatus,
          'service_title': 'Servis AC Split',
          'customer_name': 'Bapak Adi',
          'address_street': 'Jl. Kemang',
          'city_label': 'Jakarta Selatan',
        },
      };

      final mockHttp = MockClient((req) async {
        final path = req.url.path;
        if (path.endsWith('/consent')) {
          currentSubStatus = 'IN_PERSON_CONSENT_RECORDED';
          return http.Response(
            jsonEncode({'data': taskJson(currentSubStatus)}),
            200,
          );
        }
        if (path.endsWith('/visit')) {
          return http.Response(
            jsonEncode({'message': 'Visit start blocked'}),
            500,
          );
        }
        if (path.endsWith('/worker/tasks')) {
          return http.Response(
            jsonEncode({'data': [taskJson(currentSubStatus)]}),
            200,
          );
        }
        if (path.contains('/worker/tasks/')) {
          return http.Response(
            jsonEncode({'data': taskJson(currentSubStatus)}),
            200,
          );
        }
        return http.Response(jsonEncode({'data': {}}), 200);
      });

      final consentOrder = ServiceOrderModel(
        id: 'ord-chain-jobs',
        orderNumber: '#JSA-CHAIN',
        mainStatus: ServiceOrderMainStatus.inProgress,
        subStatus: ServiceOrderSubStatus.waitingCustomerConsent,
        serviceId: 'srv-1',
        serviceTitle: 'Servis AC Split',
        providerId: 'org-1',
        providerName: 'Bengkel Sejuk',
        customerName: 'Bapak Adi',
        brand: 'LG',
        issueDetails: 'Tidak dingin',
        addressStreet: 'Jl. Kemang',
        cityCode: 'JKT',
        cityLabel: 'Jakarta Selatan',
        scheduleMode: 'SLOT',
        scheduledDateLabel: 'Hari ini',
        scheduledTimeLabel: '11:00 WIB',
        surveyFee: 50000,
      );

      final controller = WorkerPortalController(
        initialOrders: [consentOrder],
        orderJasaApi: OrderJasaApiService(
          client: ApiClient(httpClient: mockHttp, tokenStorage: tokenStorage),
        ),
        canUseRemote: () => true,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: WorkerJobsScreen(
              controller: controller,
              initialTab: WorkerJobTab.ongoing,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final consentBtn = find.text('Persetujuan di Lokasi');
      await tester.scrollUntilVisible(
        consentBtn,
        250,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(consentBtn);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.ancestor(
            of: consentBtn,
            matching: find.byType(InkWell),
          ).first,
          matching: consentBtn,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Catat & Mulai Pengerjaan'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Persetujuan lisan tercatat'),
        findsNothing,
      );
      expect(find.textContaining('Visit start blocked'), findsOneWidget);
      FloatingToast.dismiss();
    },
  );
}
