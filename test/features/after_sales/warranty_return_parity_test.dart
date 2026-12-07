import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/after_sales/controllers/after_sales_controller.dart';
import 'package:servio_mobile/features/after_sales/models/after_sales_models.dart';
import 'package:servio_mobile/features/after_sales/screens/return_detail_screen.dart';
import 'package:servio_mobile/features/after_sales/screens/warranties_hub_screen.dart';
import 'package:servio_mobile/features/after_sales/screens/warranty_detail_screen.dart';
import 'package:servio_mobile/features/after_sales/widgets/claim_progress_timeline.dart';
import 'package:servio_mobile/features/after_sales/widgets/return_shipping_form_sheet.dart';
import 'package:servio_mobile/features/after_sales/widgets/warranty_certificate_sheet.dart';
import 'package:servio_mobile/features/after_sales/widgets/warranty_claim_sheet.dart';
import 'package:servio_mobile/features/spay/controllers/spay_wallet_controller.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrap({
  required Widget child,
  ThemeMode themeMode = ThemeMode.light,
  double textScale = 1.0,
  List<String>? pushedRoutes,
}) {
  return MaterialApp(
    key: UniqueKey(),
    theme: AppTheme.light(),
    darkTheme: AppTheme.dark(),
    themeMode: themeMode,
    builder: (context, inner) {
      final media = MediaQuery.of(context);
      return MediaQuery(
        data: media.copyWith(textScaler: TextScaler.linear(textScale)),
        child: inner ?? const SizedBox.shrink(),
      );
    },
    onGenerateRoute: (settings) {
      if (settings.name != null) pushedRoutes?.add(settings.name!);
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Dest')),
          body: Text('Route: ${settings.name}'),
        ),
      );
    },
    home: child,
  );
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(FloatingToast.dismiss);

  group('Phase 7 Task 2: Models & Controller Actions', () {
    test(
      'activateProductWarranty, approvePaidWorkQuote, confirmReplacementReceived, escalateOrReportRejectedClaim & optional tracking 6-field return shipping',
      () {
        final spay = SPayWalletController();
        final controller = AfterSalesController(spayWalletController: spay);
        addTearDown(() {
          controller.dispose();
          spay.dispose();
        });

        expect(controller.pendingActivationWarranties.length, 1);
        final activated = controller.activateProductWarranty('wrm-04');
        expect(activated?.needsActivation, isFalse);
        expect(activated?.isActive, isTrue);
        expect(controller.pendingActivationWarranties, isEmpty);
        expect(controller.activeWarranties.any((w) => w.id == 'wrm-04'), isTrue);

        final approvedQuote = controller.approvePaidWorkQuote('case-wrm-01');
        expect(approvedQuote?.paidWorkQuote?.customerApproved, isTrue);

        final confirmedRep = controller.confirmReplacementReceived('case-wrm-03');
        expect(confirmedRep?.status, AfterSalesMainStatus.completed);
        expect(confirmedRep?.replacementShipment?.shippingStatus, 'DELIVERED');

        final reportedRejected = controller.escalateOrReportRejectedClaim(
          'case-wrm-05',
          reason: 'Segel unit utuh saat teknisi datang.',
        );
        expect(reportedRejected?.escalatedToSupport, isTrue);
        expect(
          reportedRejected?.supportReportReason,
          'Segel unit utuh saat teknisi datang.',
        );

        // Empty tracking number supported for Kurir Toko / direct drop-off
        final shipped = controller.submitReturnShipping(
          'case-wrm-02',
          courierName: 'Kurir Toko',
          trackingNumber: '',
          claimedFee: 15000,
          shippingReceiptRef: 'foto_resi_kurir_toko.jpg',
          feeProofRef: 'nota_ongkir.jpg',
          customerNotes: 'Diserahkan langsung ke penerima gudang.',
        );
        expect(shipped?.status, AfterSalesMainStatus.inResolution);
        expect(
          shipped?.returnTrackingNumber,
          'Pengantaran Langsung / Kurir Toko',
        );
        expect(shipped?.returnShippingReceiptRef, 'foto_resi_kurir_toko.jpg');
        expect(shipped?.returnFeeProofRef, 'nota_ongkir.jpg');
        expect(
          shipped?.returnCustomerNotes,
          'Diserahkan langsung ke penerima gudang.',
        );
        final syncedReturn = controller.findReturnById('ret-201');
        expect(syncedReturn?.status, ReturnShipmentStatus.returnShipped);
        expect(syncedReturn?.shippingReceiptRef, 'foto_resi_kurir_toko.jpg');
      },
    );
  });

  group('Phase 7 Task 2: WarrantiesHubScreen, Certificate & ClaimSheet', () {
    testWidgets(
      'supports Menunggu Konfirmasi activation, WarrantyCertificateSheet, Garansi Jasa/Barang tabs, subtab actions & Riwayat filter',
      (tester) async {
        final controller = AfterSalesController();
        addTearDown(controller.dispose);
        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          _wrap(
            pushedRoutes: pushedRoutes,
            child: WarrantiesHubScreen(controller: controller),
          ),
        );
        await tester.pumpAndSettle();

        // Pending activation card + activation
        expect(find.text('Menunggu Konfirmasi'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Aktifkan Garansi Produk'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Aktifkan Garansi Produk'));
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        expect(controller.pendingActivationWarranties, isEmpty);

        // Open WarrantyCertificateSheet from Garansi Jasa tab
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('warranty_top_tab_service')),
          -300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('warranty_top_tab_service')),
          -300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.byKey(const ValueKey('warranty_top_tab_service')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lihat Sertifikat').first);
        await tester.pumpAndSettle();
        expect(find.byType(WarrantyCertificateSheet), findsOneWidget);
        expect(find.text('Bebas Biaya (Rp 0)'), findsOneWidget);
        expect(find.text('Cakupan Garansi'), findsOneWidget);
        expect(find.text('Pengecualian'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Buka Pesanan Asal'),
          150,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.ensureVisible(find.text('Buka Pesanan Asal'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Buka Pesanan Asal'));
        await tester.pumpAndSettle();
        expect(pushedRoutes.last, RouteNames.orderDetail('ord-109'));
        await tester.pageBack();
        await tester.pumpAndSettle();

        // Service card "Ajukan Klaim Garansi" shows Rework & Refund, NOT Replacement
        await tester.tap(find.text('Ajukan Klaim Garansi').first);
        await tester.pumpAndSettle();
        expect(find.byType(WarrantyClaimSheet), findsOneWidget);
        expect(find.text('Perbaikan Ulang Teknisi'), findsOneWidget);
        expect(find.text('Refund ke S-Pay'), findsOneWidget);
        expect(find.text('Tukar Unit Baru'), findsNothing);
        await tester.tap(find.byTooltip('Tutup'));
        await tester.pumpAndSettle();

        // Service Perbaikan Ulang sub-tab: inline solution decision
        await tester.tap(find.byKey(const ValueKey('warranty_subtab_solution')));
        await tester.pumpAndSettle();
        expect(find.text('Terima Solusi'), findsOneWidget);
        expect(find.text('Tolak'), findsOneWidget);

        // Switch to Barang -> Retur & Tukar sub-tab -> Konfirmasi Unit Diterima
        await tester.tap(find.byKey(const ValueKey('warranty_top_tab_product')));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Konfirmasi Unit Diterima'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await Scrollable.ensureVisible(
          tester.element(find.text('Konfirmasi Unit Diterima')),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Konfirmasi Unit Diterima'));
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        expect(
          controller.resolveWarrantyOrCase('case-wrm-03').claimCase?.status,
          AfterSalesMainStatus.completed,
        );

        // Barang Riwayat shows resolved product case & Jasa Riwayat shows expired service warranty
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('warranty_subtab_history')),
          -300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.byKey(const ValueKey('warranty_subtab_history')));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('#CLM-2026-04 · #PRD-2026-202'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('#CLM-2026-04 · #PRD-2026-202'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('warranty_top_tab_service')),
          -300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.byKey(const ValueKey('warranty_top_tab_service')));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Cuci AC Split Rutin & Drainase'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Cuci AC Split Rutin & Drainase'), findsOneWidget);
      },
    );

    testWidgets(
      'WarrantyClaimSheet filters Product solutions to Replacement & Refund only',
      (tester) async {
        final controller = AfterSalesController();
        addTearDown(controller.dispose);
        final productWarranty = controller.activeWarranties.firstWhere(
          (w) => w.category == AfterSalesCategory.product,
        );

        await tester.pumpWidget(
          _wrap(
            child: Scaffold(
              body: SingleChildScrollView(
                child: WarrantyClaimSheet(
                  controller: controller,
                  warranty: productWarranty,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tukar Unit Baru'), findsOneWidget);
        expect(find.text('Refund ke S-Pay'), findsOneWidget);
        expect(find.text('Perbaikan Ulang Teknisi'), findsNothing);
        expect(find.text('Order & Masa Aktif'), findsOneWidget);
        expect(find.text('Cakupan Garansi'), findsOneWidget);
        expect(find.text('foto_sampel_kendala.jpg'), findsNothing);
      },
    );
  });

  group('Phase 7 Task 2: 6-Field ReturnShipping & ReturnDetailScreen', () {
    testWidgets(
      'ReturnShippingFormSheet submits 6 fields with optional trackingNumber',
      (tester) async {
        final controller = AfterSalesController();
        addTearDown(controller.dispose);
        final c = controller.resolveWarrantyOrCase('case-wrm-02').claimCase!;

        await tester.pumpWidget(
          _wrap(
            child: Builder(
              builder: (ctx) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => ReturnShippingFormSheet.show(
                      ctx,
                      controller: controller,
                      claimCase: c,
                    ),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('return_shipping_courier_field')),
          'Kurir Toko',
        );
        await tester.enterText(
          find.byKey(const Key('return_shipping_fee_field')),
          '15000',
        );
        await tester.enterText(
          find.byKey(const Key('return_shipping_receipt_ref_field')),
          'foto_serah_terima.jpg',
        );
        await tester.enterText(
          find.byKey(const Key('return_shipping_fee_proof_field')),
          'bukti_ongkir.jpg',
        );
        await tester.enterText(
          find.byKey(const Key('return_shipping_notes_field')),
          'Diantar langsung pagi hari',
        );
        await tester.ensureVisible(find.text('Simpan Resi Retur'));
        await tester.tap(find.text('Simpan Resi Retur'));
        await tester.pumpAndSettle();

        final updated = controller.resolveWarrantyOrCase('case-wrm-02').claimCase!;
        expect(updated.returnCourierName, 'Kurir Toko');
        expect(
          updated.returnTrackingNumber,
          'Pengantaran Langsung / Kurir Toko',
        );
        expect(updated.returnShippingReceiptRef, 'foto_serah_terima.jpg');
        expect(updated.returnFeeProofRef, 'bukti_ongkir.jpg');
        expect(updated.returnCustomerNotes, 'Diantar langsung pagi hari');
      },
    );

    testWidgets(
      'ReturnDetailScreen renders WarehouseReceipt, QC Inspection, 3-Component Shipping, Finance S-Pay & Rejected banner',
      (tester) async {
        final controller = AfterSalesController();
        addTearDown(controller.dispose);
        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          _wrap(
            pushedRoutes: pushedRoutes,
            child: ReturnDetailScreen(
              returnId: 'ret-202',
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('RMA-2026-0202'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Penerimaan Barang Retur'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Penerimaan Barang Retur'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Hasil Pemeriksaan Toko'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Hasil Pemeriksaan Toko'), findsOneWidget);
        expect(find.text('Sesuai Klaim'), findsOneWidget);
        expect(find.text('Dikembalikan ke Stok Toko'), findsWidgets);
        await tester.scrollUntilVisible(
          find.text('Rincian Biaya Pengiriman (3 Komponen)'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.text('Rincian Biaya Pengiriman (3 Komponen)'),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(
          find.text('Buka Saldo S-Pay'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Buka Saldo S-Pay'));
        await tester.tap(find.text('Buka Saldo S-Pay'));
        await tester.pumpAndSettle();
        expect(pushedRoutes.last, RouteNames.spay);

        await tester.pumpWidget(
          _wrap(
            child: ReturnDetailScreen(
              returnId: 'ret-203',
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Pengajuan Retur Ditolak Toko'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Tidak Sesuai'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Tidak Sesuai'), findsOneWidget);
      },
    );
  });

  group('Phase 7 Task 2: WarrantyDetailScreen & Adaptive Timeline', () {
    testWidgets(
      'renders PaidWorkQuote approval, ReworkJobTracker, Evidence Lightbox, Reason-Input Report Modal & no-claim SLA cards',
      (tester) async {
        final controller = AfterSalesController();
        addTearDown(controller.dispose);

        // 1. No-claim warranty detail shows 3 guarantee explainer cards
        await tester.pumpWidget(
          _wrap(
            child: WarrantyDetailScreen(
              warrantyId: 'wrm-01',
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Respon Mitra Maks. 3 Hari'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Respon Mitra Maks. 3 Hari'), findsOneWidget);
        expect(find.text('Biaya Pelanggan Rp 0'), findsOneWidget);
        expect(find.text('Jaminan Dana S-Pay'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Buka Pesanan Asal'),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Buka Pesanan Asal'), findsOneWidget);

        // 1b. Pending-activation & expired certificates render accurate status labels
        await tester.pumpWidget(
          _wrap(
            child: WarrantyDetailScreen(
              warrantyId: 'wrm-04',
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Menunggu Aktivasi Garansi'), findsWidgets);
        await tester.scrollUntilVisible(
          find.text('Aktifkan Garansi Produk Anda'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Aktifkan Garansi Produk Anda'), findsOneWidget);

        await tester.pumpWidget(
          _wrap(
            child: WarrantyDetailScreen(
              warrantyId: 'wrm-03',
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Masa Garansi Telah Berakhir'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Masa Garansi Telah Berakhir'), findsOneWidget);

        // 2. case-wrm-01: PaidWorkQuote + ReworkJobTracker + Evidence Lightbox + Timeline Popover
        await tester.pumpWidget(
          _wrap(
            child: WarrantyDetailScreen(
              warrantyId: 'case-wrm-01',
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tap timeline step opens popover sheet
        final stepFinder = find.textContaining('Teknisi Terima');
        await tester.scrollUntilVisible(
          stepFinder,
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await Scrollable.ensureVisible(
          tester.element(stepFinder),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        await tester.tap(stepFinder);
        await tester.pumpAndSettle();
        expect(find.text('Tutup Detail Tahap'), findsOneWidget);
        await tester.tap(find.text('Tutup Detail Tahap'));
        await tester.pumpAndSettle();

        // Tap evidence photo chip opens lightbox
        await tester.scrollUntilVisible(
          find.text('foto_pompa_1.jpg'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('foto_pompa_1.jpg'));
        await tester.tap(find.text('foto_pompa_1.jpg'));
        await tester.pumpAndSettle();
        expect(find.text('Pratinjau Bukti (1/2)'), findsOneWidget);
        await tester.tap(find.text('Tutup Pratinjau'));
        await tester.pumpAndSettle();

        // Approve PaidWorkQuote
        await tester.scrollUntilVisible(
          find.text('Setujui Pekerjaan Berbayar'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Setujui Pekerjaan Berbayar'));
        await tester.tap(find.text('Setujui Pekerjaan Berbayar'));
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        expect(
          controller
              .resolveWarrantyOrCase('case-wrm-01')
              .claimCase
              ?.paidWorkQuote
              ?.customerApproved,
          isTrue,
        );

        // 3. case-wrm-05 (Rejected) -> Reason-Input Report Modal
        await tester.pumpWidget(
          _wrap(
            child: WarrantyDetailScreen(
              warrantyId: 'case-wrm-05',
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Pengajuan Klaim Ditolak Mitra'), findsOneWidget);
        expect(find.text('Konfirmasi Selesai'), findsNothing);
        await tester.tap(find.text('Laporkan Masalah').first);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('report_issue_reason_field')),
          'Unit outdoor terpasang sesuai SOP tanpa benturan.',
        );
        await tester.tap(find.text('Kirim Laporan'));
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        expect(
          controller
              .resolveWarrantyOrCase('case-wrm-05')
              .claimCase
              ?.escalatedToSupport,
          isTrue,
        );
      },
    );

    testWidgets(
      'ClaimProgressTimeline builds adaptive 3/5/6 steps per branch',
      (tester) async {
        final controller = AfterSalesController();
        addTearDown(controller.dispose);

        final rework = controller.resolveWarrantyOrCase('case-wrm-01').claimCase!;
        final refund = controller.resolveWarrantyOrCase('case-wrm-04').claimCase!;
        final replaceWithReturn =
            controller.resolveWarrantyOrCase('case-wrm-03').claimCase!;
        final rejected = controller.resolveWarrantyOrCase('case-wrm-05').claimCase!;

        // 6-step rework
        await tester.pumpWidget(
          _wrap(child: Scaffold(body: SingleChildScrollView(child: ClaimProgressTimeline(claimCase: rework)))),
        );
        expect(find.textContaining('Teknisi Menuju Lokasi'), findsOneWidget);

        // 5-step refund
        await tester.pumpWidget(
          _wrap(child: Scaffold(body: SingleChildScrollView(child: ClaimProgressTimeline(claimCase: refund)))),
        );
        expect(find.textContaining('Dana di S-Pay'), findsOneWidget);

        // 6-step replacement w/ return
        await tester.pumpWidget(
          _wrap(
            child: Scaffold(
              body: SingleChildScrollView(
                child: ClaimProgressTimeline(claimCase: replaceWithReturn),
              ),
            ),
          ),
        );
        expect(find.textContaining('Pemeriksaan Toko'), findsOneWidget);

        // 3-step rejected + dynamic evidence step merge
        await tester.pumpWidget(
          _wrap(
            child: Scaffold(
              body: SingleChildScrollView(
                child: ClaimProgressTimeline(claimCase: rejected),
              ),
            ),
          ),
        );
        expect(find.text('Ditolak'), findsOneWidget);

        final withEvidence = controller.addAdditionalEvidence(
          'case-wrm-01',
          note: 'Foto tambahan sambungan hisap terlampir.',
        )!;
        await tester.pumpWidget(
          _wrap(
            child: Scaffold(
              body: SingleChildScrollView(
                child: ClaimProgressTimeline(claimCase: withEvidence),
              ),
            ),
          ),
        );
        expect(find.text('Bukti Tambahan Dikirim'), findsOneWidget);
      },
    );

    testWidgets(
      '360px + 1.3x TextScaler Dark Mode overflow safety across all upgraded screens & sheets',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 780));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final controller = AfterSalesController();
        addTearDown(controller.dispose);

        for (final screen in [
          WarrantiesHubScreen(controller: controller, initialTab: 0),
          WarrantiesHubScreen(controller: controller, initialTab: 1),
          WarrantiesHubScreen(controller: controller, initialTab: 2),
          WarrantiesHubScreen(controller: controller, initialTab: 3),
          WarrantiesHubScreen(
            controller: controller,
            initialTab: 1,
            initialCategory: AfterSalesCategory.service,
          ),
          WarrantyDetailScreen(warrantyId: 'wrm-01', controller: controller),
          WarrantyDetailScreen(
            warrantyId: 'case-wrm-01',
            controller: controller,
          ),
          WarrantyDetailScreen(
            warrantyId: 'case-wrm-03',
            controller: controller,
          ),
          WarrantyDetailScreen(
            warrantyId: 'case-wrm-04',
            controller: controller,
          ),
          WarrantyDetailScreen(
            warrantyId: 'case-wrm-05',
            controller: controller,
          ),
          ReturnDetailScreen(returnId: 'ret-201', controller: controller),
          ReturnDetailScreen(returnId: 'ret-202', controller: controller),
          ReturnDetailScreen(returnId: 'ret-203', controller: controller),
        ]) {
          await tester.pumpWidget(
            _wrap(
              themeMode: ThemeMode.dark,
              textScale: 1.3,
              child: screen,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
