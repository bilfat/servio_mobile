import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fixtures/test_seeded_controllers.dart';

import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/theme/app_colors.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/service_orders/controllers/service_order_controller.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_models.dart';
import 'package:servio_mobile/features/service_orders/screens/service_order_detail_screen.dart';
import 'package:servio_mobile/features/service_orders/services/order_jasa_api_service.dart';
import 'package:servio_mobile/features/service_orders/widgets/complete_summary_sheet.dart';
import 'package:servio_mobile/features/service_orders/widgets/confirm_completion_sheet.dart';
import 'package:servio_mobile/features/service_orders/widgets/diagnosis_review_sheet.dart';
import 'package:servio_mobile/features/service_orders/widgets/follow_up_booking_sheet.dart';
import 'package:servio_mobile/features/service_orders/widgets/order_action_sheets.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_order_sticky_bar.dart';
import 'package:servio_mobile/features/service_orders/widgets/sparepart_source_sheet.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  Widget buildSheetLauncher({
    required void Function(BuildContext context) onLaunch,
    List<String>? pushedRoutes,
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
        onGenerateRoute: (settings) {
          if (settings.name != null) {
            pushedRoutes?.add(settings.name!);
          }
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => Scaffold(body: Text('Route: ${settings.name}')),
          );
        },
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => onLaunch(context),
                child: const Text('Buka Sheet'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  group('SparepartSourceSheet & DiagnosisReviewSheet', () {
    testWidgets(
      'SparepartSourceSheet recalculates customerOwn to Rp 0 and increments diagnosis version',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildSheetLauncher(
            onLaunch: (ctx) => showSparepartSourceSheet(
              ctx,
              controller: controller,
              orderId: 'ord-108',
            ),
          ),
        );
        await tester.tap(find.text('Buka Sheet'));
        await tester.pumpAndSettle();

        expect(find.byType(SparepartSourceSheet), findsOneWidget);
        expect(find.textContaining('Rp 430.000'), findsWidgets);
        expect(find.textContaining('Rp 615.000'), findsWidgets);

        // Switch first sparepart item to Milik Pelanggan Sendiri (Rp 0)
        final ownChip = find.text('Milik Pelanggan Sendiri (Rp 0)').first;
        await tester.ensureVisible(ownChip);
        await tester.tap(ownChip);
        await tester.pumpAndSettle();

        // Live recalculation: sparepart 65.000, total 185.000 + 65.000 = 250.000
        expect(find.textContaining('Rp 65.000'), findsWidgets);
        expect(find.textContaining('Rp 250.000'), findsWidgets);

        final saveBtn = find.text('Simpan Sumber Sparepart');
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        final updated = controller.findOrderById('ord-108')!;
        expect(updated.diagnosis!.version, 2);
        expect(updated.diagnosis!.spareparts.first.source, SparepartSource.customerOwn);
        expect(updated.diagnosis!.spareparts.first.lineTotal, 0);
        expect(updated.sparepartTotal, 65000);
      },
    );

    testWidgets(
      'DiagnosisReviewSheet supports approving diagnosis and live sparepart update',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildSheetLauncher(
            onLaunch: (ctx) => showDiagnosisReviewSheet(
              ctx,
              controller: controller,
              orderId: 'ord-108',
            ),
          ),
        );
        await tester.tap(find.text('Buka Sheet'));
        await tester.pumpAndSettle();

        expect(find.byType(DiagnosisReviewSheet), findsOneWidget);
        expect(find.text('Versi v1'), findsOneWidget);
        expect(find.textContaining('IC driver relay pada mainboard PCB'), findsOneWidget);

        // Open nested SparepartSourceSheet and change source
        final changePartBtn = find.text('Ubah Sumber Sparepart');
        await tester.ensureVisible(changePartBtn);
        await tester.tap(changePartBtn);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Milik Pelanggan Sendiri (Rp 0)').first);
        await tester.pumpAndSettle();
        final saveBtn = find.text('Simpan Sumber Sparepart');
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        // DiagnosisReviewSheet reflects v2 immediately
        expect(find.text('Versi v2'), findsOneWidget);

        final approveBtn = find.text('Setujui Biaya');
        await tester.ensureVisible(approveBtn);
        await tester.tap(approveBtn);
        await tester.pumpAndSettle();

        final updated = controller.findOrderById('ord-108')!;
        expect(updated.subStatus, ServiceOrderSubStatus.executionPending);
      },
    );

    testWidgets(
      'DiagnosisReviewSheet validates rejectReason >= 5 chars before rejecting',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildSheetLauncher(
            onLaunch: (ctx) => showDiagnosisReviewSheet(
              ctx,
              controller: controller,
              orderId: 'ord-108',
            ),
          ),
        );
        await tester.tap(find.text('Buka Sheet'));
        await tester.pumpAndSettle();

        final rejectToggle = find.text('Tolak Diagnosa');
        await tester.ensureVisible(rejectToggle);
        await tester.tap(rejectToggle);
        await tester.pumpAndSettle();

        final submitReject = find.text('Kirim Penolakan Diagnosa');
        await tester.ensureVisible(submitReject);
        await tester.tap(submitReject);
        await tester.pumpAndSettle();

        expect(find.textContaining('minimal 5 karakter'), findsOneWidget);
        expect(
          controller.findOrderById('ord-108')!.subStatus,
          ServiceOrderSubStatus.waitingCustomerConsent,
        );

        await tester.enterText(
          find.byType(TextFormField).last,
          'Biaya perbaikan melebihi anggaran saya',
        );
        await tester.ensureVisible(submitReject);
        await tester.tap(submitReject);
        await tester.pumpAndSettle();

        final updated = controller.findOrderById('ord-108')!;
        expect(updated.subStatus, ServiceOrderSubStatus.cancelledPriceRejected);
        expect(
          updated.diagnosis!.rejectReason,
          'Biaya perbaikan melebihi anggaran saya',
        );
      },
    );
  });

  group('ConfirmCompletionSheet, CompleteSummarySheet & FollowUpBookingSheet', () {
    testWidgets(
      'ConfirmCompletionSheet gates completion until all 3 checkboxes are checked',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildSheetLauncher(
            onLaunch: (ctx) => showConfirmCompletionSheet(
              ctx,
              controller: controller,
              orderId: 'ord-109',
            ),
          ),
        );
        await tester.tap(find.text('Buka Sheet'));
        await tester.pumpAndSettle();

        expect(find.byType(ConfirmCompletionSheet), findsOneWidget);

        final confirmBtn = find.text('Konfirmasi Pekerjaan Selesai');
        await tester.ensureVisible(confirmBtn);
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();

        // Still awaiting confirmation & shows validation hint
        expect(
          controller.findOrderById('ord-109')!.subStatus,
          ServiceOrderSubStatus.awaitingCustomerConfirmation,
        );
        expect(find.textContaining('centang'), findsWidgets);

        await tester.tap(find.text('Unit sudah berfungsi normal'));
        await tester.tap(find.text('Teknisi telah membersihkan area kerja'));
        await tester.tap(find.text('Saya siap melepas dana Escrow ke mitra'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(confirmBtn);
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();

        final completed = controller.findOrderById('ord-109')!;
        expect(completed.subStatus, ServiceOrderSubStatus.completedNormal);
        expect(completed.mainStatus, ServiceOrderMainStatus.completed);
      },
    );

    testWidgets(
      'CompleteSummarySheet switches tabs across Semua and Bagian A..I',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);
        final order = controller.findOrderById('ord-109')!;

        await tester.pumpWidget(
          buildSheetLauncher(
            theme: AppTheme.dark(),
            onLaunch: (ctx) => showCompleteSummarySheet(ctx, order: order),
          ),
        );
        await tester.tap(find.text('Buka Sheet'));
        await tester.pumpAndSettle();

        expect(find.byType(CompleteSummarySheet), findsOneWidget);
        final activeTabText = tester.widget<Text>(find.text('Semua'));
        expect(activeTabText.style?.color, ServioColorTokens.onPrimary);
        expect(find.text('A. Identitas Order'), findsWidgets);
        expect(find.text('I. Timeline Audit'), findsWidgets);

        // Tap tab E (Diagnosa)
        final tabE = find.text('Bagian E');
        await tester.ensureVisible(tabE);
        await tester.tap(tabE);
        await tester.pumpAndSettle();
        expect(find.text('E. Diagnosa'), findsOneWidget);
        expect(find.text('B. Keluhan Awal'), findsNothing);

        // Tap tab H (Rincian Biaya)
        final tabH = find.text('Bagian H');
        await tester.ensureVisible(tabH);
        await tester.tap(tabH);
        await tester.pumpAndSettle();
        expect(find.text('H. Rincian Biaya'), findsOneWidget);
        expect(find.textContaining('Rp 310.000'), findsWidgets);

        // Back to Semua
        final tabAll = find.text('Semua');
        await tester.ensureVisible(tabAll);
        await tester.tap(tabAll);
        await tester.pumpAndSettle();
        expect(find.text('A. Identitas Order'), findsWidgets);
        expect(find.text('H. Rincian Biaya'), findsWidgets);
      },
    );

    testWidgets(
      'FollowUpBookingSheet creates Rp 0 survey-free follow-up order and navigates to detail',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);
        final pushedRoutes = <String>[];
        final sourceOrder = controller.findOrderById('ord-103')!;
        final initialCount = controller.orders.length;

        await tester.pumpWidget(
          buildSheetLauncher(
            pushedRoutes: pushedRoutes,
            onLaunch: (ctx) => showFollowUpBookingSheet(
              ctx,
              controller: controller,
              sourceOrder: sourceOrder,
            ),
          ),
        );
        await tester.tap(find.text('Buka Sheet'));
        await tester.pumpAndSettle();

        expect(find.byType(FollowUpBookingSheet), findsOneWidget);
        expect(find.textContaining('Rp 0'), findsWidgets);

        final submitBtn = find.text('Buat Booking Lanjutan (Rp 0)');
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(controller.orders.length, initialCount);

        // Pick 14:00 WIB slot and check both mandatory checkboxes
        await tester.tap(find.text('14:00 WIB'));
        await tester.pumpAndSettle();
        final checkboxes = find.byType(Checkbox);
        expect(checkboxes, findsNWidgets(2));
        await tester.tap(checkboxes.at(0));
        await tester.tap(checkboxes.at(1));
        await tester.pumpAndSettle();

        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(controller.orders.length, initialCount + 1);
        final created = controller.orders.first;
        expect(created.surveyFee, 0);
        expect(created.isSurveyPaid, isTrue);
        expect(created.rebookFromOrderId, 'ord-103');
        expect(created.scheduledTimeLabel, '14:00 WIB');
        expect(pushedRoutes, contains(RouteNames.orderDetail(created.id)));
      },
    );

    testWidgets(
      'FollowUpBookingSheet renders technician proposal notes/parts, Chat Teknisi CTA, and submits POST /orders/{id}/follow-up-confirm',
      (tester) async {
        var confirmCalled = false;
        Map<String, dynamic>? sentBody;
        final mockClient = MockClient((req) async {
          if (req.url.path.endsWith('/orders/ord-103/follow-up-confirm') &&
              req.method == 'POST') {
            confirmCalled = true;
            sentBody = jsonDecode(req.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode(<String, dynamic>{
                'success': true,
                'data': <String, dynamic>{
                  'id': 'ord-fu-remote-900',
                  'order_no': '#SRV-2026-FU900',
                  'status': 'PAID_WAITING_DISPATCH',
                  'service_offering_id': 'srv-perbaikan-ac',
                  'provider_org_id': 'prv-sejuk-jaya',
                  'provider_name': 'Sejuk Jaya Teknik',
                  'diagnosis_fee_idr': 0,
                  'complaint_text': 'Lanjutan pemasangan kapasitor inverter.',
                },
              }),
              200,
            );
          }
          return http.Response('{"success":true,"data":{}}', 200);
        });

        final apiService = OrderJasaApiService(
          client: ApiClient(httpClient: mockClient, tokenStorage: TokenStorage()),
          baseUrl: 'http://127.0.0.1:8007/api/v1/order-jasa',
        );
        final baseSource = createSeededServiceOrderController()
            .findOrderById('ord-103')!;
        final enrichedSource = baseSource.copyWith(
          followUpDraft: WorkerFollowUpDraftModel(
            originalOrderId: baseSource.id,
            serviceId: baseSource.serviceId,
            serviceTitle: baseSource.serviceTitle,
            providerId: baseSource.providerId,
            providerName: baseSource.providerName,
            complaintSummary: baseSource.followUpDraft!.complaintSummary,
            diagnosisSummary: baseSource.followUpDraft!.diagnosisSummary,
            requiredSpareparts: baseSource.followUpDraft!.requiredSpareparts,
            recommendedDate: 'Besok',
            recommendedSlot: '15:00 WIB',
            notes: 'Sparepart tiba besok pagi, teknisi siap pasang ulang.',
          ),
        );
        final controller = ServiceOrderController(
          apiService: apiService,
          canUseRemote: () => true,
          initialOrders: <ServiceOrderModel>[enrichedSource],
        );
        addTearDown(controller.dispose);
        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          buildSheetLauncher(
            pushedRoutes: pushedRoutes,
            onLaunch: (ctx) => showFollowUpBookingSheet(
              ctx,
              controller: controller,
              sourceOrder: enrichedSource,
            ),
          ),
        );
        await tester.tap(find.text('Buka Sheet'));
        await tester.pumpAndSettle();

        expect(
          find.text('Sparepart tiba besok pagi, teknisi siap pasang ulang.'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Kapasitor Kompresor Inverter 35uF/450V'),
          findsOneWidget,
        );
        expect(find.textContaining('15:00 WIB'), findsWidgets);

        final chatBtn = find.byKey(const Key('followup_chat_worker_btn'));
        expect(chatBtn, findsOneWidget);
        final chatLabel = find.descendant(
          of: chatBtn,
          matching: find.text('Chat Teknisi'),
        );
        await tester.ensureVisible(chatLabel);
        await tester.pumpAndSettle();
        await tester.tap(chatLabel);
        await tester.pumpAndSettle();
        expect(pushedRoutes, contains(startsWith(RouteNames.chat)));
        Navigator.of(
          tester.element(find.textContaining('Route: ${RouteNames.chat}')),
        ).pop();
        await tester.pumpAndSettle();

        final checkboxes = find.byType(Checkbox);
        await tester.ensureVisible(checkboxes.at(0));
        await tester.tap(checkboxes.at(0));
        await tester.tap(checkboxes.at(1));
        await tester.pumpAndSettle();

        final submitBtn = find.text('Buat Booking Lanjutan (Rp 0)');
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        FloatingToast.dismiss();

        expect(confirmCalled, isTrue);
        expect(sentBody?['scheduled_start_at'], isNotNull);
        expect(
          sentBody?['notes'],
          'Sparepart tiba besok pagi, teknisi siap pasang ulang.',
        );
        expect(controller.findOrderById('ord-fu-remote-900'), isNotNull);
        expect(
          pushedRoutes,
          contains(RouteNames.orderDetail('ord-fu-remote-900')),
        );
      },
    );

    testWidgets(
      'ServiceOrderDetailScreen renders delay banner and enriched follow-up notice',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);
        final base103 = controller.findOrderById('ord-103')!;
        final delayedFollowUpOrder = base103.copyWith(
          delayMinutes: 25,
          delayReason: 'Hujan deras di Jl. Kemang',
          delayedAtLabel: '13:10 WIB',
          followUpDraft: WorkerFollowUpDraftModel(
            originalOrderId: base103.id,
            serviceId: base103.serviceId,
            serviceTitle: base103.serviceTitle,
            providerId: base103.providerId,
            providerName: base103.providerName,
            complaintSummary: base103.followUpDraft!.complaintSummary,
            diagnosisSummary: base103.followUpDraft!.diagnosisSummary,
            requiredSpareparts: base103.followUpDraft!.requiredSpareparts,
            recommendedDate: 'Besok',
            recommendedSlot: '11:00 WIB',
            notes: 'Unit siap dikerjakan ulang besok.',
          ),
        );
        final customController = ServiceOrderController(
          initialOrders: <ServiceOrderModel>[delayedFollowUpOrder],
        );
        addTearDown(customController.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: ServiceOrderDetailScreen(
              orderId: 'ord-103',
              serviceOrderController: customController,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('order_detail_delay_banner')), findsOneWidget);
        expect(find.textContaining('+25 menit'), findsOneWidget);
        expect(find.textContaining('Hujan deras di Jl. Kemang'), findsOneWidget);
        expect(
          find.text('Unit siap dikerjakan ulang besok.'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Sparepart dibutuhkan: 1 item'),
          findsOneWidget,
        );
        expect(
          find.text('Konfirmasi Follow-Up (Rp 0)'),
          findsOneWidget,
        );
      },
    );
  });

  group('OrderActionSheets (Payment, Cancel, History, Review, Warranty)', () {
    testWidgets(
      'ServicePaymentSheet switches payment method, copies VA, and executes payOrder',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildSheetLauncher(
            onLaunch: (ctx) => showServicePaymentSheet(
              ctx,
              controller: controller,
              orderId: 'ord-106',
            ),
          ),
        );
        await tester.tap(find.text('Buka Sheet'));
        await tester.pumpAndSettle();

        expect(find.byType(ServicePaymentSheet), findsOneWidget);
        // ord-106 remaining payable = 150.000 + 78.000 - 50.000 = Rp 178.000
        expect(find.textContaining('Rp 178.000'), findsWidgets);

        final mandiriVa = find.text('Mandiri Virtual Account');
        await tester.ensureVisible(mandiriVa);
        await tester.tap(mandiriVa);
        await tester.pumpAndSettle();

        final copyVaBtn = find.text('Salin Nomor VA');
        expect(copyVaBtn, findsOneWidget);
        await tester.ensureVisible(copyVaBtn);
        await tester.tap(copyVaBtn);
        await tester.pumpAndSettle();

        final confirmPay = find.text('Konfirmasi Pembayaran');
        await tester.ensureVisible(confirmPay);
        await tester.tap(confirmPay);
        await tester.pumpAndSettle();

        final updated = controller.findOrderById('ord-106')!;
        expect(updated.isExecutionPaid, isTrue);
        expect(updated.paymentMethod, ServicePaymentMethod.mandiriVa);
        expect(updated.subStatus, ServiceOrderSubStatus.priceApproved);
      },
    );

    testWidgets(
      'CancelOrderSheet validates reason >= 5 chars and cancels order',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildSheetLauncher(
            onLaunch: (ctx) => showCancelOrderSheet(
              ctx,
              controller: controller,
              orderId: 'ord-105',
            ),
          ),
        );
        await tester.tap(find.text('Buka Sheet'));
        await tester.pumpAndSettle();

        expect(find.byType(CancelOrderSheet), findsOneWidget);

        final cancelBtn = find.text('Batalkan Pesanan');
        await tester.tap(cancelBtn);
        await tester.pumpAndSettle();
        expect(find.textContaining('minimal 5 karakter'), findsOneWidget);
        expect(
          controller.findOrderById('ord-105')!.mainStatus,
          ServiceOrderMainStatus.pendingPayment,
        );

        await tester.enterText(
          find.byType(TextFormField).first,
          'Saya salah memilih tanggal jadwal',
        );
        await tester.tap(cancelBtn);
        await tester.pumpAndSettle();

        final updated = controller.findOrderById('ord-105')!;
        expect(updated.mainStatus, ServiceOrderMainStatus.cancelled);
        expect(updated.cancelReason, 'Saya salah memilih tanggal jadwal');
      },
    );

    testWidgets(
      'OrderActivityHistorySheet displays chronological audit log and upcoming milestones',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);
        final order = controller.findOrderById('ord-104')!;

        await tester.pumpWidget(
          buildSheetLauncher(
            onLaunch: (ctx) => showOrderActivityHistorySheet(ctx, order: order),
          ),
        );
        await tester.tap(find.text('Buka Sheet'));
        await tester.pumpAndSettle();

        expect(find.byType(OrderActivityHistorySheet), findsOneWidget);
        expect(find.text('Teknisi Sedang Menuju Lokasi'), findsOneWidget);
        expect(find.text('Langkah Mendatang'), findsOneWidget);
      },
    );

    testWidgets(
      'OrderReviewSheet submits 1-5 star rating and review via submitOrderReview',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildSheetLauncher(
            onLaunch: (ctx) => showOrderReviewSheet(
              ctx,
              controller: controller,
              orderId: 'ord-102',
            ),
          ),
        );
        await tester.tap(find.text('Buka Sheet'));
        await tester.pumpAndSettle();

        expect(find.byType(OrderReviewSheet), findsOneWidget);
        await tester.tap(find.byTooltip('Bintang 5'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField).first,
          'Teknisi rapi dan hasil perbaikan pipa tidak bocor lagi.',
        );
        await tester.tap(find.text('Kirim Ulasan'));
        await tester.pumpAndSettle();

        final reviewed = controller.findOrderById('ord-102')!;
        expect(reviewed.customerRating, 5);
        expect(
          reviewed.customerReview,
          'Teknisi rapi dan hasil perbaikan pipa tidak bocor lagi.',
        );
      },
    );

    testWidgets(
      'WarrantyClaimQuickSheet validates reason and navigates to warranties center',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);
        final pushedRoutes = <String>[];
        final order = controller.findOrderById('ord-102')!;

        await tester.pumpWidget(
          buildSheetLauncher(
            pushedRoutes: pushedRoutes,
            onLaunch: (ctx) => showWarrantyClaimQuickSheet(ctx, order: order),
          ),
        );
        await tester.tap(find.text('Buka Sheet'));
        await tester.pumpAndSettle();

        expect(find.byType(WarrantyClaimQuickSheet), findsOneWidget);
        expect(find.textContaining('45 Hari'), findsWidgets);

        await tester.tap(find.text('Ajukan Klaim Garansi'));
        await tester.pumpAndSettle();
        expect(find.text('Keluhan garansi minimal 5 karakter.'), findsOneWidget);

        await tester.enterText(
          find.byType(TextFormField).first,
          'Sambungan kran kembali menetes halus',
        );
        await tester.tap(find.text('Ajukan Klaim Garansi'));
        await tester.pumpAndSettle();

        // Also verify direct navigation option works when reopened
        await tester.tap(find.text('Buka Sheet'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lihat Pusat Garansi'));
        await tester.pumpAndSettle();
        expect(pushedRoutes, contains(RouteNames.warranties));
      },
    );

    testWidgets(
      'ServiceOrderDetailScreen opens real modals by default when callbacks are omitted',
      (tester) async {
        final controller = createSeededServiceOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark(),
            home: ServiceOrderDetailScreen(
              orderId: 'ord-108',
              serviceOrderController: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.descendant(
            of: find.byType(ServiceOrderStickyBar),
            matching: find.text('Tinjau Diagnosa'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(DiagnosisReviewSheet), findsOneWidget);
      },
    );
  });

  group('Zero Overflow Safety (360px + 1.3x textScaler Dark Mode)', () {
    testWidgets('all 10 modals render with zero overflow at 360px 1.3x Dark', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final controller = createSeededServiceOrderController();
      addTearDown(controller.dispose);

      final launchers = <void Function(BuildContext)>[
        (ctx) => showSparepartSourceSheet(ctx, controller: controller, orderId: 'ord-108'),
        (ctx) => showDiagnosisReviewSheet(ctx, controller: controller, orderId: 'ord-108'),
        (ctx) => showConfirmCompletionSheet(ctx, controller: controller, orderId: 'ord-109'),
        (ctx) => showCompleteSummarySheet(ctx, order: controller.findOrderById('ord-109')!),
        (ctx) => showFollowUpBookingSheet(ctx, controller: controller, sourceOrder: controller.findOrderById('ord-103')!),
        (ctx) => showOrderActivityHistorySheet(ctx, order: controller.findOrderById('ord-104')!),
        (ctx) => showCancelOrderSheet(ctx, controller: controller, orderId: 'ord-105'),
        (ctx) => showServicePaymentSheet(ctx, controller: controller, orderId: 'ord-106'),
        (ctx) => showOrderReviewSheet(ctx, controller: controller, orderId: 'ord-102'),
        (ctx) => showWarrantyClaimQuickSheet(ctx, order: controller.findOrderById('ord-102')!),
      ];

      for (final launch in launchers) {
        await tester.pumpWidget(
          buildSheetLauncher(
            theme: AppTheme.dark(),
            width: 360,
            height: 740,
            textScale: 1.3,
            onLaunch: launch,
          ),
        );
        await tester.tap(find.text('Buka Sheet'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.byTooltip('Tutup'));
        await tester.pumpAndSettle();
      }
    });

    testWidgets(
      'FollowUpDraftNotice and StickyBar hide confirm CTA for ACTIVATED and EXPIRED drafts',
      (tester) async {
        final base103 = createSeededServiceOrderController().findOrderById('ord-103')!;

        final activatedOrder = base103.copyWith(
          followUpDraft: WorkerFollowUpDraftModel(
            originalOrderId: base103.id,
            serviceId: base103.serviceId,
            serviceTitle: base103.serviceTitle,
            providerId: base103.providerId,
            providerName: base103.providerName,
            complaintSummary: base103.followUpDraft!.complaintSummary,
            diagnosisSummary: base103.followUpDraft!.diagnosisSummary,
            status: 'ACTIVATED',
            activatedOrderId: 'ord-fu-777',
          ),
        );

        final activatedCtrl = ServiceOrderController(
          initialOrders: <ServiceOrderModel>[activatedOrder],
        );
        addTearDown(activatedCtrl.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: ServiceOrderDetailScreen(
              orderId: 'ord-103',
              serviceOrderController: activatedCtrl,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Order Lanjutan Aktif'), findsOneWidget);
        expect(find.text('#ord-fu-777'), findsOneWidget);
        expect(find.text('Konfirmasi Follow-Up (Rp 0)'), findsNothing);
        expect(
          find.descendant(
            of: find.byType(ServiceOrderStickyBar),
            matching: find.text('Lanjutkan Perbaikan'),
          ),
          findsNothing,
        );

        final expiredOrder = base103.copyWith(
          followUpDraft: WorkerFollowUpDraftModel(
            originalOrderId: base103.id,
            serviceId: base103.serviceId,
            serviceTitle: base103.serviceTitle,
            providerId: base103.providerId,
            providerName: base103.providerName,
            complaintSummary: base103.followUpDraft!.complaintSummary,
            diagnosisSummary: base103.followUpDraft!.diagnosisSummary,
            status: 'EXPIRED',
          ),
        );

        final expiredCtrl = ServiceOrderController(
          initialOrders: <ServiceOrderModel>[expiredOrder],
        );
        addTearDown(expiredCtrl.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: ServiceOrderDetailScreen(
              orderId: 'ord-103',
              serviceOrderController: expiredCtrl,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Draft Follow-Up Kedaluwarsa'), findsOneWidget);
        expect(find.text('Konfirmasi Follow-Up (Rp 0)'), findsNothing);
        expect(
          find.descendant(
            of: find.byType(ServiceOrderStickyBar),
            matching: find.text('Lanjutkan Perbaikan'),
          ),
          findsNothing,
        );
      },
    );
  });
}
