import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/after_sales/controllers/after_sales_controller.dart';
import 'package:servio_mobile/features/after_sales/models/after_sales_models.dart';
import 'package:servio_mobile/features/after_sales/screens/complaint_mediation_screen.dart';
import 'package:servio_mobile/features/after_sales/screens/order_review_screen.dart';
import 'package:servio_mobile/features/after_sales/screens/return_detail_screen.dart';
import 'package:servio_mobile/features/after_sales/screens/return_eligibility_screen.dart';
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

  group('Returns Eligibility & Detail (CUST-25)', () {
    testWidgets(
      'ReturnEligibilityScreen evaluates eligible return & ReturnDetailScreen submits return resi',
      (tester) async {
        final controller = AfterSalesController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _wrapTest(child: ReturnEligibilityScreen(controller: controller)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Cek Kelayakan Retur'), findsOneWidget);
        await tester.tap(find.textContaining('Video unboxing'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Periksa Kelayakan Retur'));
        await tester.tap(find.text('Periksa Kelayakan Retur'));
        await tester.pumpAndSettle();
        expect(find.textContaining('ELIGIBLE'), findsOneWidget);
        expect(find.textContaining('Garansi Produk'), findsWidgets);

        await tester.pumpWidget(
          _wrapTest(
            child: ReturnDetailScreen(
              returnId: 'ret-201',
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('RMA-2026-0201'), findsOneWidget);
        expect(find.text('Salin Alamat'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.byKey(const Key('return_detail_courier_field')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.enterText(
          find.byKey(const Key('return_detail_courier_field')),
          'SiCepat Express',
        );
        await tester.enterText(
          find.byKey(const Key('return_detail_tracking_field')),
          'SC88776655',
        );
        await tester.scrollUntilVisible(
          find.text('Kirim Nomor Resi'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Kirim Nomor Resi'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Kirim Nomor Resi'));
        await tester.pumpAndSettle();
        expect(
          controller.findReturnById('ret-201')?.status,
          ReturnShipmentStatus.returnShipped,
        );
      },
    );
  });

  group('ComplaintMediationScreen & OrderReviewScreen (CUST-26)', () {
    testWidgets(
      'ComplaintMediationScreen appends customer reply and appeals full refund to S-Pay',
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
            child: ComplaintMediationScreen(
              caseId: 'disp-901',
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('#MED-2026-901'), findsOneWidget);
        expect(find.textContaining('Rekomendasi Putusan CS'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.byKey(const Key('dispute_reply_field')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.enterText(
          find.byKey(const Key('dispute_reply_field')),
          'Kapasitor masih berdengung dan outdoor mati lagi.',
        );
        await tester.scrollUntilVisible(
          find.text('Kirim Balasan'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Kirim Balasan'));
        await tester.pumpAndSettle();
        expect(
          find.text('Kapasitor masih berdengung dan outdoor mati lagi.'),
          findsOneWidget,
        );

        await tester.scrollUntilVisible(
          find.text('Ajukan Banding (Minta Refund Penuh)'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Ajukan Banding (Minta Refund Penuh)'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Supervisor Resolusi Servio (2x24 jam)'), findsWidgets);
        await tester.enterText(
          find.byKey(const Key('appeal_reason_field')),
          'Unit outdoor masih mati total setelah teknisi datang.',
        );
        await tester.ensureVisible(find.text('Konfirmasi Banding'));
        await tester.tap(find.text('Konfirmasi Banding'));
        await tester.pumpAndSettle();
        expect(
          controller.findDisputeById('disp-901')?.status,
          DisputeCaseStatus.underAppeal,
        );
        expect(spay.availableBalance, initialSpay);
        await tester.scrollUntilVisible(
          find.text('Banding Dalam Peninjauan'),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Banding Dalam Peninjauan'), findsOneWidget);
      },
    );

    testWidgets(
      'OrderReviewScreen enforces 1x permanent multi-target submission with preset tags and 3-photo cap',
      (tester) async {
        final controller = AfterSalesController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _wrapTest(
            child: OrderReviewScreen(orderId: 'ord-109', controller: controller),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kirim Ulasan Permanen'), findsOneWidget);
        await tester.tap(find.text('Sangat Tepat Waktu'));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Kirim Ulasan Permanen'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        for (var i = 0; i < 4; i++) {
          final addPhoto = find.textContaining('Tambah Foto Ulasan');
          if (addPhoto.evaluate().isNotEmpty) {
            await tester.ensureVisible(addPhoto);
            await tester.tap(addPhoto);
            await tester.pumpAndSettle();
          }
        }
        expect(find.textContaining('3/3'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('order_review_comment_field')),
          'Teknisi datang tepat waktu dan hasil sangat rapi.',
        );
        await tester.scrollUntilVisible(
          find.text('Kirim Ulasan Permanen'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Kirim Ulasan Permanen'));
        await tester.pumpAndSettle();

        // Transitions permanently into read-only verified review view
        expect(find.text('Ulasan Anda Telah Terverifikasi'), findsOneWidget);
        expect(find.text('Kirim Ulasan Permanen'), findsNothing);
      },
    );

    testWidgets(
      '360px + 1.3x textScaler Dark Mode overflow safety across Returns, Mediation & Reviews',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 780));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final controller = AfterSalesController();
        addTearDown(controller.dispose);

        for (final screen in [
          ReturnEligibilityScreen(controller: controller),
          ReturnDetailScreen(returnId: 'ret-201', controller: controller),
          ComplaintMediationScreen(caseId: 'disp-901', controller: controller),
          OrderReviewScreen(orderId: 'ord-109', controller: controller),
        ]) {
          await tester.pumpWidget(
            _wrapTest(themeMode: ThemeMode.dark, textScale: 1.3, child: screen),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
