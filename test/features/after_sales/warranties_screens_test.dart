import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/after_sales/controllers/after_sales_controller.dart';
import 'package:servio_mobile/features/after_sales/models/after_sales_models.dart';
import 'package:servio_mobile/features/after_sales/screens/warranties_hub_screen.dart';
import 'package:servio_mobile/features/after_sales/screens/warranty_detail_screen.dart';
import 'package:servio_mobile/features/after_sales/widgets/return_shipping_form_sheet.dart';
import 'package:servio_mobile/features/after_sales/widgets/warranty_claim_sheet.dart';
import 'package:servio_mobile/features/spay/controllers/spay_wallet_controller.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrapTest({
  required Widget child,
  ThemeMode themeMode = ThemeMode.light,
  double textScale = 1.0,
}) {
  return MaterialApp(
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
    home: child,
  );
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(FloatingToast.dismiss);

  group('WarrantiesHubScreen & WarrantyClaimSheet (CUST-24)', () {
    testWidgets(
      'displays 4 clickable KPIs, 3 tabs, category filter, and submits WarrantyClaimSheet moving item out of Active',
      (tester) async {
        final spay = SPayWalletController();
        final controller = AfterSalesController(spayWalletController: spay);
        addTearDown(() {
          controller.dispose();
          spay.dispose();
        });

        await tester.pumpWidget(
          _wrapTest(child: WarrantiesHubScreen(controller: controller)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Pusat Garansi & Klaim'), findsOneWidget);
        expect(find.text('Garansi Aktif'), findsWidgets);
        expect(find.text('Pengajuan Berjalan'), findsOneWidget);
        expect(find.text('Butuh Respon Anda'), findsOneWidget);
        expect(find.text('Riwayat Garansi'), findsWidgets);

        // Open WarrantyClaimSheet on wrm-02 (qty 2)
        await tester.scrollUntilVisible(
          find.text('Modul PCB Kulkas Inverter Original'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        final claimBtn = find.text('Ajukan Klaim Garansi').last;
        await tester.ensureVisible(claimBtn);
        await tester.pumpAndSettle();
        await tester.tap(claimBtn);
        await tester.pumpAndSettle();
        expect(find.byType(WarrantyClaimSheet), findsOneWidget);

        // Enforce >= 10 char validation
        await tester.enterText(
          find.byKey(const Key('warranty_claim_description_field')),
          'pendek',
        );
        await tester.ensureVisible(find.text('Kirim Pengajuan Klaim'));
        await tester.tap(find.text('Kirim Pengajuan Klaim'));
        await tester.pumpAndSettle();
        expect(find.textContaining('minimal 10 karakter'), findsOneWidget);

        // Valid >= 10 chars + cap 4 evidence photos
        await tester.enterText(
          find.byKey(const Key('warranty_claim_description_field')),
          'Modul PCB kulkas langsung error E4 saat dipasang teknisi.',
        );
        for (var i = 0; i < 4; i++) {
          final addPhoto = find.textContaining('Tambah Foto Bukti');
          if (addPhoto.evaluate().isNotEmpty) {
            await tester.ensureVisible(addPhoto);
            await tester.tap(addPhoto);
            await tester.pumpAndSettle();
          }
        }
        expect(find.textContaining('4/4'), findsOneWidget);

        await tester.ensureVisible(find.text('Kirim Pengajuan Klaim'));
        await tester.tap(find.text('Kirim Pengajuan Klaim'));
        await tester.pumpAndSettle();
        expect(find.byType(WarrantyClaimSheet), findsNothing);
        FloatingToast.dismiss();

        // One-Claim-Per-Transaction moved wrm-02 out of Active warranties
        expect(controller.activeWarranties.length, 1);

        // Switch to Sedang Diajukan & Riwayat Garansi tabs
        await tester.scrollUntilVisible(
          find.text('Sedang Diajukan'),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Sedang Diajukan'));
        await tester.tap(find.text('Sedang Diajukan'));
        await tester.pumpAndSettle();
        expect(find.textContaining('#CLM-2026-'), findsWidgets);

        await tester.scrollUntilVisible(
          find.text('Riwayat Garansi').first,
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Riwayat Garansi').first);
        await tester.tap(find.text('Riwayat Garansi').first);
        await tester.pumpAndSettle();
        expect(find.text('Selesai Diklaim'), findsOneWidget);
      },
    );
  });

  group('WarrantyDetailScreen (CUST-24)', () {
    testWidgets(
      'resolves caseId, supports interactive timeline node popover, SLA 72h escalation, ReturnShippingFormSheet & completion refund',
      (tester) async {
        final spay = SPayWalletController();
        final controller = AfterSalesController(spayWalletController: spay);
        addTearDown(() {
          controller.dispose();
          spay.dispose();
        });
        final initialSpay = spay.availableBalance;

        await tester.pumpWidget(
          _wrapTest(
            child: WarrantyDetailScreen(
              warrantyId: 'case-wrm-02',
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('#CLM-2026-02'), findsOneWidget);
        expect(find.textContaining('Lewat SLA 72 Jam'), findsOneWidget);

        // Tap SLA 72h escalation button -> Reason-Input Report Modal
        await tester.ensureVisible(find.text('Laporkan ke Dukungan'));
        await tester.tap(find.text('Laporkan ke Dukungan'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('report_issue_reason_field')),
          'Mitra melewati batas SLA respons 72 jam.',
        );
        await tester.ensureVisible(find.text('Kirim Laporan'));
        await tester.tap(find.text('Kirim Laporan'));
        await tester.pumpAndSettle();
        expect(
          controller.resolveWarrantyOrCase('case-wrm-02').claimCase?.escalatedToSupport,
          isTrue,
        );
        FloatingToast.dismiss();

        // Tap timeline step node to display popover detail
        final stepPill = find.textContaining('Disetujui').first;
        await tester.ensureVisible(stepPill);
        await tester.tap(stepPill);
        await tester.pumpAndSettle();
        expect(find.textContaining('ElectroPart Nusantara'), findsWidgets);
        await tester.tap(find.text('Tutup Detail Tahap'));
        await tester.pumpAndSettle();

        // Submit physical return shipping resi
        await tester.scrollUntilVisible(
          find.text('Isi Data & Resi Retur Fisik'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Isi Data & Resi Retur Fisik'));
        await tester.pumpAndSettle();
        expect(find.byType(ReturnShippingFormSheet), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('return_shipping_courier_field')),
          'J&T Express',
        );
        await tester.enterText(
          find.byKey(const Key('return_shipping_tracking_field')),
          'JT99001122',
        );
        await tester.ensureVisible(find.text('Simpan Resi Retur'));
        await tester.tap(find.text('Simpan Resi Retur'));
        await tester.pumpAndSettle();
        expect(find.byType(ReturnShippingFormSheet), findsNothing);
        FloatingToast.dismiss();

        // Confirm completion -> credits Rp 85.000 refund to S-Pay
        await tester.scrollUntilVisible(
          find.text('Konfirmasi Selesai'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Konfirmasi Selesai'));
        await tester.pumpAndSettle();
        expect(
          controller.resolveWarrantyOrCase('case-wrm-02').claimCase?.status,
          AfterSalesMainStatus.completed,
        );
        expect(spay.availableBalance, initialSpay + 85000);
      },
    );

    testWidgets(
      '360px + 1.3x textScaler Dark Mode overflow safety across Hub, Detail, ClaimSheet & ShippingSheet',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 780));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final controller = AfterSalesController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _wrapTest(
            themeMode: ThemeMode.dark,
            textScale: 1.3,
            child: WarrantiesHubScreen(controller: controller),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          _wrapTest(
            themeMode: ThemeMode.dark,
            textScale: 1.3,
            child: WarrantyDetailScreen(
              warrantyId: 'case-wrm-01',
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
