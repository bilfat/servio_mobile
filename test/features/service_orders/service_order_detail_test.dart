import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fixtures/test_seeded_controllers.dart';

import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/service_orders/controllers/service_order_controller.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_models.dart';
import 'package:servio_mobile/features/service_orders/screens/service_order_detail_screen.dart';
import 'package:servio_mobile/features/service_orders/widgets/follow_up_booking_sheet.dart';
import 'package:servio_mobile/features/service_orders/widgets/order_action_sheets.dart';
import 'package:servio_mobile/features/service_orders/widgets/order_status_hero_config.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_order_info_cards.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_order_sticky_bar.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_order_timeline_address_section.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_selected_detail_card.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_stage_banner.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_timeline_card.dart';
import 'package:servio_mobile/shared/widgets/countdown_timer_pill.dart';
import 'package:servio_mobile/shared/widgets/empty_state_view.dart';
import 'package:servio_mobile/shared/widgets/shopee_order_detail_cards.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  Widget buildDetailHarness({
    required String orderId,
    required ServiceOrderController controller,
    List<String>? pushedRoutes,
    ThemeData? theme,
    double width = 390,
    double height = 844,
    double textScale = 1.0,
    void Function(BuildContext, dynamic)? onOpenDiagnosisModal,
    void Function(BuildContext, dynamic)? onOpenSparepartModal,
    void Function(BuildContext, dynamic)? onOpenConfirmCompletionModal,
    void Function(BuildContext, dynamic)? onOpenActivityHistoryModal,
    void Function(BuildContext, dynamic)? onOpenFollowUpModal,
  }) {
    return MediaQuery(
      data: MediaQueryData(
        size: Size(width, height),
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        theme: theme ?? AppTheme.light(),
        onGenerateRoute: (settings) {
          if (settings.name != null) {
            pushedRoutes?.add(settings.name!);
          }
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => Scaffold(body: Text('Route: ${settings.name}')),
          );
        },
        home: ServiceOrderDetailScreen(
          orderId: orderId,
          serviceOrderController: controller,
          onOpenDiagnosisModal: onOpenDiagnosisModal,
          onOpenSparepartModal: onOpenSparepartModal,
          onOpenConfirmCompletionModal: onOpenConfirmCompletionModal,
          onOpenActivityHistoryModal: onOpenActivityHistoryModal,
          onOpenFollowUpModal: onOpenFollowUpModal,
        ),
      ),
    );
  }

  group('ServiceOrderDetailScreen - Stage Banner & Timeline', () {
    testWidgets(
      'expands 14-stage stepper and 8-step vertical timeline audit log',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);

        var historyModalOpened = false;

        await tester.pumpWidget(
          buildDetailHarness(
            orderId: 'ord-104',
            controller: controller,
            onOpenActivityHistoryModal: (_, _) => historyModalOpened = true,
          ),
        );
        await tester.pumpAndSettle();

        // Unified Card 1 shows active stage label; tapping > opens Full Timeline sheet
        expect(find.byType(OrderTimelineAddressCard), findsOneWidget);
        expect(find.textContaining('Tahap 4 dari 14'), findsOneWidget);
        await tester.tap(find.byKey(const Key('order_timeline_expand_tap')));
        await tester.pumpAndSettle();

        expect(find.byType(ServiceStageBanner), findsOneWidget);
        expect(find.text('Tutup 14 Tahap'), findsOneWidget);
        expect(find.text('Order'), findsOneWidget);
        expect(find.text('OTW'), findsOneWidget);

        // Collapse and re-expand 14-stage stepper inside sheet
        await tester.tap(find.text('Tutup 14 Tahap'));
        await tester.pumpAndSettle();
        expect(find.text('Lihat Semua 14 Tahap'), findsOneWidget);
        await tester.tap(find.text('Lihat Semua 14 Tahap'));
        await tester.pumpAndSettle();
        expect(find.text('Tutup 14 Tahap'), findsOneWidget);

        final horizontalStepper = find.descendant(
          of: find.byType(ServiceStageBanner),
          matching: find.byType(Scrollable),
        );
        final selesaiInBanner = find.descendant(
          of: find.byType(ServiceStageBanner),
          matching: find.text('Selesai'),
        );
        await tester.scrollUntilVisible(
          selesaiInBanner,
          200,
          scrollable: horizontalStepper,
        );
        expect(selesaiInBanner, findsOneWidget);

        // Scroll inside bottom sheet to 8-step timeline
        final sheetScroll = find
            .descendant(
              of: find.byType(BottomSheet),
              matching: find.byType(Scrollable),
            )
            .first;
        final timelineFinder = find.byType(ServiceTimelineCard);
        await tester.scrollUntilVisible(
          timelineFinder,
          200,
          scrollable: sheetScroll,
        );
        await tester.pumpAndSettle();
        expect(timelineFinder, findsOneWidget);

        expect(find.text('Pesanan Dibuat'), findsOneWidget);
        expect(find.text('Selesai & Garansi'), findsOneWidget);

        final auditToggle = find.textContaining('Log Aktivitas');
        await tester.ensureVisible(auditToggle);
        expect(find.text('Teknisi Sedang Menuju Lokasi'), findsOneWidget);
        // Toggle collapse & re-expand audit log
        await tester.tap(auditToggle);
        await tester.pumpAndSettle();
        await tester.tap(auditToggle);
        await tester.pumpAndSettle();
        expect(find.text('Teknisi Sedang Menuju Lokasi'), findsOneWidget);

        final fullHistoryBtn = find.text('Lihat Riwayat Lengkap');
        await tester.scrollUntilVisible(
          fullHistoryBtn,
          150,
          scrollable: sheetScroll,
        );
        await tester.ensureVisible(fullHistoryBtn);
        await tester.tap(fullHistoryBtn);
        await tester.pumpAndSettle();
        expect(historyModalOpened, isTrue);
      },
    );
  });

  group('ServiceOrderDetailScreen - All 5 Main Status Hero Panels', () {
    testWidgets('PENDING_PAYMENT (ord-105) shows countdown & Bayar Sekarang route', (
      tester,
    ) async {
      final controller = createSeededServiceOrderController();
      addTearDown(controller.dispose);
      final pushedRoutes = <String>[];

      await tester.pumpWidget(
        buildDetailHarness(
          orderId: 'ord-105',
          controller: controller,
          pushedRoutes: pushedRoutes,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(OrderTimelineAddressCard), findsOneWidget);
      expect(find.byType(ServiceOrderAddressSection), findsOneWidget);
      expect(find.byType(ServiceOrderStickyBar), findsOneWidget);
      expect(find.text('Menunggu Bayar Survei'), findsAtLeastNWidgets(1));
      expect(find.byType(CountdownTimerPill), findsOneWidget);
      final stickyPayBtn = find.descendant(
        of: find.byType(ServiceOrderStickyBar),
        matching: find.text('Bayar Sekarang'),
      );
      expect(stickyPayBtn, findsOneWidget);

      await tester.tap(stickyPayBtn);
      await tester.pumpAndSettle();
      expect(find.byType(ServicePaymentSheet), findsOneWidget);

      final fullPayBtn = find.text('Buka Halaman Pembayaran');
      await tester.ensureVisible(fullPayBtn);
      await tester.tap(fullPayBtn);
      await tester.pumpAndSettle();
      expect(pushedRoutes, contains(RouteNames.servicePayment('ord-105')));
    });

    testWidgets('SCHEDULED (ord-107) shows worker card and scheduled status', (
      tester,
    ) async {
      final controller = createSeededServiceOrderController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        buildDetailHarness(orderId: 'ord-107', controller: controller),
      );
      await tester.pumpAndSettle();

      expect(find.text('Teknisi Terjadwal'), findsAtLeastNWidgets(1));
      expect(find.byType(AssignedWorkerCard), findsOneWidget);
      expect(find.text('Teknisi Bertugas'), findsOneWidget);
      expect(find.text('Terkonfirmasi'), findsOneWidget);
      expect(find.text('Tim Rina Kusuma (2 Cleaner)'), findsAtLeastNWidgets(1));
      expect(find.text('Chat'), findsOneWidget);
      expect(find.text('Telepon'), findsOneWidget);
    });

    testWidgets('IN_PROGRESS tracking (ord-104) navigates to live tracking', (
      tester,
    ) async {
      final controller = createSeededServiceOrderController();
      addTearDown(controller.dispose);
      final pushedRoutes = <String>[];

      await tester.pumpWidget(
        buildDetailHarness(
          orderId: 'ord-104',
          controller: controller,
          pushedRoutes: pushedRoutes,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Teknisi Sedang OTW'), findsAtLeastNWidgets(1));
      expect(find.text('Lacak Teknisi'), findsOneWidget);

      await tester.tap(find.text('Lacak Teknisi'));
      await tester.pumpAndSettle();
      expect(pushedRoutes, contains(RouteNames.trackingService('ord-104')));
    });

    testWidgets(
      'IN_PROGRESS consent (ord-108) shows diagnosis summary & modal hooks',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);
        var diagnosisOpened = false;
        var sparepartOpened = false;

        await tester.pumpWidget(
          buildDetailHarness(
            orderId: 'ord-108',
            controller: controller,
            onOpenDiagnosisModal: (_, _) => diagnosisOpened = true,
            onOpenSparepartModal: (_, _) => sparepartOpened = true,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Menunggu Persetujuan Biaya'), findsAtLeastNWidgets(1));
        final stickyDiagnosisBtn = find.descendant(
          of: find.byType(ServiceOrderStickyBar),
          matching: find.text('Tinjau Diagnosa'),
        );
        final stickySparepartBtn = find.descendant(
          of: find.byType(ServiceOrderStickyBar),
          matching: find.text('Ubah Sparepart'),
        );
        expect(stickyDiagnosisBtn, findsOneWidget);
        expect(stickySparepartBtn, findsOneWidget);

        await tester.tap(stickyDiagnosisBtn);
        await tester.pumpAndSettle();
        expect(diagnosisOpened, isTrue);

        await tester.tap(stickySparepartBtn);
        await tester.pumpAndSettle();
        expect(sparepartOpened, isTrue);

        // Card 3 is ServiceSelectedDetailCard and Card 4 is DiagnosisSummaryCard
        await tester.scrollUntilVisible(
          find.byType(ServiceSelectedDetailCard),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byType(ServiceSelectedDetailCard), findsOneWidget);
        await tester.scrollUntilVisible(
          find.textContaining('Modul PCB Digital Kulkas'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.textContaining('Modul PCB inverter gagal mengirim tegangan'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'IN_PROGRESS awaiting confirmation (ord-109) shows proof card & Before-After preview',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);
        var confirmOpened = false;

        await tester.pumpWidget(
          buildDetailHarness(
            orderId: 'ord-109',
            controller: controller,
            onOpenConfirmCompletionModal: (_, _) => confirmOpened = true,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Menunggu Konfirmasi Anda'), findsAtLeastNWidgets(1));
        final stickyConfirmBtn = find.descendant(
          of: find.byType(ServiceOrderStickyBar),
          matching: find.text('Pekerjaan Telah Selesai'),
        );
        final stickyProofBtn = find.descendant(
          of: find.byType(ServiceOrderStickyBar),
          matching: find.text('Lihat Bukti'),
        );
        expect(stickyConfirmBtn, findsOneWidget);
        expect(stickyProofBtn, findsOneWidget);

        await tester.tap(stickyConfirmBtn);
        await tester.pumpAndSettle();
        expect(confirmOpened, isTrue);

        // Scroll to WorkProofCard and tap Before thumbnail
        final beforeThumb = find.text('before_suhu_26c.jpg');
        await tester.scrollUntilVisible(
          beforeThumb,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(beforeThumb);
        await tester.pumpAndSettle();
        await tester.tap(beforeThumb);
        await tester.pumpAndSettle();

        expect(find.text('Pratinjau Foto Bukti'), findsOneWidget);
        await tester.tap(find.byTooltip('Tutup'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets('COMPLETED (ord-102) shows Beri Ulasan & Ajukan Garansi', (
      tester,
    ) async {
      final controller = createSeededServiceOrderController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        buildDetailHarness(orderId: 'ord-102', controller: controller),
      );
      await tester.pumpAndSettle();

      expect(find.text('Selesai'), findsAtLeastNWidgets(1));
      expect(
        find.descendant(
          of: find.byType(ServiceOrderStickyBar),
          matching: find.text('Beri Ulasan'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(ServiceOrderStickyBar),
          matching: find.text('Ajukan Klaim Garansi'),
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'CANCELLED_SPAREPART_UNAVAILABLE (ord-103) shows warning banner & Pesan Ulang Bebas Survei',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);
        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          buildDetailHarness(
            orderId: 'ord-103',
            controller: controller,
            pushedRoutes: pushedRoutes,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Batal: Sparepart Kosong'), findsAtLeastNWidgets(1));
        expect(find.text('Jaminan S-Pay 100% Refund'), findsOneWidget);

        // Verify Dihentikan pada Tahap 7 inside Full Timeline sheet (>)
        await tester.tap(find.byKey(const Key('order_timeline_expand_tap')));
        await tester.pumpAndSettle();
        expect(find.textContaining('Dihentikan pada Tahap 7'), findsOneWidget);
        await tester.tap(find.byTooltip('Tutup'));
        await tester.pumpAndSettle();

        final stickyFollowUp = find.descendant(
          of: find.byType(ServiceOrderStickyBar),
          matching: find.text('Lanjutkan Perbaikan'),
        );
        expect(stickyFollowUp, findsOneWidget);

        await tester.tap(stickyFollowUp);
        await tester.pumpAndSettle();
        expect(find.byType(FollowUpBookingSheet), findsOneWidget);
        expect(find.textContaining('Rp 0'), findsWidgets);
      },
    );
  });

  group('ServiceOrderDetailScreen - Exhaustive SubStatus, Legacy & Empty State', () {
    test('OrderStatusHeroConfig covers all 27 ServiceOrderSubStatus values', () {
      final base = createSeededServiceOrderController().findOrderById('ord-104')!;
      for (final subStatus in ServiceOrderSubStatus.values) {
        final sample = base.copyWith(
          mainStatus: subStatus.mainStatus,
          subStatus: subStatus,
        );
        final config = OrderStatusHeroConfig.fromOrder(sample);
        expect(config.title, isNotEmpty);
        expect(config.responsibleParty, isNotEmpty);
        expect(config.nextStepHint, isNotEmpty);
      }
    });

    testWidgets(
      'resolves SRV- legacy ID with badge and shows EmptyStateView for unknown ID',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildDetailHarness(orderId: 'SRV-2026-104', controller: controller),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Kompatibilitas ID Legacy'), findsOneWidget);
        expect(find.text('#SRV-2026-104'), findsAtLeastNWidgets(1));

        await tester.pumpWidget(
          buildDetailHarness(
            orderId: 'ord-unknown-999',
            controller: controller,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(EmptyStateView), findsOneWidget);
        expect(find.text('Pesanan Jasa Tidak Ditemukan'), findsOneWidget);
      },
    );

    testWidgets(
      'renders ord-108 & ord-109 at 360px + 1.3x textScaler Dark Mode with zero overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);

        for (final id in const ['ord-108', 'ord-109']) {
          await tester.pumpWidget(
            MediaQuery(
              data: const MediaQueryData(
                size: Size(360, 740),
                textScaler: TextScaler.linear(1.3),
              ),
              child: MaterialApp(
                theme: AppTheme.dark(),
                home: ServiceOrderDetailScreen(
                  key: ValueKey(id),
                  orderId: id,
                  serviceOrderController: controller,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // Open Full Timeline sheet (>) and verify 14-stage banner with zero overflow
          await tester.tap(find.byKey(const Key('order_timeline_expand_tap')));
          await tester.pumpAndSettle();
          expect(find.byType(ServiceStageBanner), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.tap(find.byTooltip('Tutup'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // Scroll all the way down through every card
          final scrollable = find.byType(Scrollable).first;
          await tester.fling(scrollable, const Offset(0, -600), 1000);
          await tester.pumpAndSettle();
          await tester.fling(scrollable, const Offset(0, -600), 1000);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      '_openChat routes Provider button to providerOwnerUserId/provider and Teknisi button to workerId/technician',
      (tester) async {
        final orderWithWorker = ServiceOrderModel(
          id: 'ord-chat-routing-1',
          orderNumber: '#SRV-CHAT-01',
          mainStatus: ServiceOrderMainStatus.inProgress,
          subStatus: ServiceOrderSubStatus.diagnosing,
          serviceId: 'srv-1',
          serviceTitle: 'Servis AC Split',
          providerId: 'org-prov-1',
          providerOwnerUserId: 'usr-owner-prov-1',
          providerName: 'Bengkel Sejuk Jaya',
          workerId: 'usr-worker-99',
          workerName: 'Teknisi Budi',
          brand: 'Daikin',
          issueDetails: 'Kurang dingin',
          addressStreet: 'Jl. Mawar 1',
          cityCode: 'JKT',
          cityLabel: 'Jakarta',
          scheduleMode: 'SEKARANG',
          scheduledDateLabel: 'Hari ini',
          scheduledTimeLabel: '10:00 WIB',
          surveyFee: 0,
          isSurveyPaid: true,
        );
        final controller = ServiceOrderController(
          initialOrders: [orderWithWorker],
        );
        addTearDown(controller.dispose);
        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          buildDetailHarness(
            orderId: 'ord-chat-routing-1',
            controller: controller,
            pushedRoutes: pushedRoutes,
          ),
        );
        await tester.pumpAndSettle();

        // 1. AppBar Provider button -> partnerRole=provider, partnerId=usr-owner-prov-1
        await tester.tap(find.byTooltip('Chat Provider'));
        await tester.pumpAndSettle();
        final providerUri = Uri.parse(pushedRoutes.last);
        expect(providerUri.path, RouteNames.chat);
        expect(providerUri.queryParameters['partnerRole'], 'provider');
        expect(providerUri.queryParameters['partnerId'], 'usr-owner-prov-1');
        expect(providerUri.queryParameters['organizationId'], 'org-prov-1');
        Navigator.of(tester.element(find.textContaining('Route:'))).pop();
        await tester.pumpAndSettle();

        // 2. AppBar Teknisi button -> partnerRole=technician, partnerId=usr-worker-99
        await tester.tap(find.byTooltip('Chat Teknisi'));
        await tester.pumpAndSettle();
        final workerUri = Uri.parse(pushedRoutes.last);
        expect(workerUri.path, RouteNames.chat);
        expect(workerUri.queryParameters['partnerRole'], 'technician');
        expect(workerUri.queryParameters['partnerId'], 'usr-worker-99');
        Navigator.of(tester.element(find.textContaining('Route:'))).pop();
        await tester.pumpAndSettle();

        // 3. Sticky bar Chat Provider button -> partnerRole=provider, partnerId=usr-owner-prov-1
        final stickyChatBtn = find.descendant(
          of: find.byType(ServiceOrderStickyBar),
          matching: find.text('Chat Provider'),
        );
        expect(stickyChatBtn, findsOneWidget);
        await tester.tap(stickyChatBtn);
        await tester.pumpAndSettle();
        final stickyUri = Uri.parse(pushedRoutes.last);
        expect(stickyUri.queryParameters['partnerRole'], 'provider');
        expect(stickyUri.queryParameters['partnerId'], 'usr-owner-prov-1');
      },
    );
  });
}
