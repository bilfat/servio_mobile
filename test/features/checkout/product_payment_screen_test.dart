import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fixtures/test_seeded_controllers.dart';

import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/core/utils/currency_formatter.dart';
import 'package:servio_mobile/features/checkout/screens/product_payment_screen.dart';
import 'package:servio_mobile/features/checkout/widgets/payment_instruction_panel.dart';
import 'package:servio_mobile/features/checkout/widgets/payment_success_view.dart';
import 'package:servio_mobile/features/product_orders/models/product_order_enums.dart';
import 'package:servio_mobile/shared/widgets/countdown_timer_pill.dart';
import 'package:servio_mobile/shared/widgets/empty_state_view.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:servio_mobile/shared/widgets/status_badge.dart';

void main() {
  final copiedValues = <String>[];

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    copiedValues.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            final args = call.arguments as Map<dynamic, dynamic>?;
            final text = args?['text']?.toString();
            if (text != null) copiedValues.add(text);
            return null;
          }
          return null;
        });
  });

  tearDown(() {
    FloatingToast.dismiss();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  Widget buildHarness(
    WidgetTester tester, {
    required Widget home,
    List<String>? pushedRoutes,
    ThemeData? theme,
    double width = 390,
    double height = 844,
    double textScale = 1.0,
  }) {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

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
            builder: (_) => Scaffold(body: Text('Dest: ${settings.name}')),
          );
        },
        home: home,
      ),
    );
  }

  Future<void> scrollToAndTap(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
  }

  Future<void> tapInSheet(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      150,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(finder);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(finder);
  }

  group('ProductPaymentScreen (CUST-18)', () {
    testWidgets('shows EmptyStateView when paymentId is unknown', (
      tester,
    ) async {
      final controller = createSeededProductOrderController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        buildHarness(
          tester,
          home: ProductPaymentScreen(
            paymentId: 'chk-unknown-999',
            productOrderController: controller,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(EmptyStateView), findsOneWidget);
      expect(find.byType(CountdownTimerPill), findsNothing);
    });

    testWidgets(
      'PENDING chk-201: dual countdowns, QRIS + Buat Ulang QR, switch to vaMandiri & vaBca, and Cek Status Pembayaran -> PAID -> PaymentSuccessView & receipt',
      (tester) async {
        final controller = createSeededProductOrderController();
        addTearDown(controller.dispose);
        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          buildHarness(
            tester,
            pushedRoutes: pushedRoutes,
            home: ProductPaymentScreen(
              paymentId: 'chk-201',
              productOrderController: controller,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));

        // Dual countdowns: checkout 6h deadline & channel deadline
        expect(find.byType(CountdownTimerPill), findsNWidgets(2));
        expect(find.textContaining('Batas Bayar'), findsOneWidget);
        expect(find.textContaining('Masa Berlaku Channel'), findsOneWidget);

        // QRIS panel & qrSeedVersion v1
        expect(find.byType(PaymentInstructionPanel), findsOneWidget);
        expect(find.textContaining('v1'), findsWidgets);

        // Tap Buat Ulang QR -> qrSeedVersion increments to 2
        await scrollToAndTap(tester, find.text('Buat Ulang QR'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(controller.findCheckoutById('chk-201')!.qrSeedVersion, 2);
        expect(find.textContaining('v2'), findsWidgets);
        FloatingToast.dismiss();
        await tester.pump();

        // Switch channel to Mandiri Bill (vaMandiri)
        await scrollToAndTap(tester, find.text('Ganti Metode Pembayaran'));
        await tester.pump(const Duration(milliseconds: 300));
        await tapInSheet(
          tester,
          find.byKey(const ValueKey('payment_channel_VA_MANDIRI')),
        );
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          controller.findCheckoutById('chk-201')!.paymentChannel,
          ProductPaymentChannel.vaMandiri,
        );
        await tester.scrollUntilVisible(
          find.text('70012'),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('70012'), findsOneWidget);
        expect(find.text('SERVIO_MANDIRI_BILL'), findsOneWidget);

        await tester.ensureVisible(find.text('Salin Kode'));
        await tester.pump();
        await tester.tap(find.text('Salin Kode'));
        await tester.pump(const Duration(milliseconds: 150));
        expect(copiedValues, contains('70012'));
        FloatingToast.dismiss();
        await tester.pump();

        await scrollToAndTap(tester, find.text('Salin Bill Key'));
        await tester.pump(const Duration(milliseconds: 150));
        expect(copiedValues.length, greaterThanOrEqualTo(2));
        FloatingToast.dismiss();
        await tester.pump();

        // Switch channel to BCA VA (vaBca) -> gatewayFee 4000 -> totalAmount 157000
        await scrollToAndTap(tester, find.text('Ganti Metode Pembayaran'));
        await tester.pump(const Duration(milliseconds: 300));
        await tapInSheet(
          tester,
          find.byKey(const ValueKey('payment_channel_VA_BCA')),
        );
        await tester.pump(const Duration(milliseconds: 300));

        final updatedCheckout = controller.findCheckoutById('chk-201')!;
        expect(updatedCheckout.paymentChannel, ProductPaymentChannel.vaBca);
        expect(updatedCheckout.totalAmount, 157000);
        await tester.scrollUntilVisible(
          find.text(CurrencyFormatter.formatIdr(157000)).first,
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.text(CurrencyFormatter.formatIdr(157000)),
          findsWidgets,
        );

        await tester.scrollUntilVisible(
          find.text('Salin VA'),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Salin VA'));
        await tester.pump();
        await tester.tap(find.text('Salin VA'));
        await tester.pump(const Duration(milliseconds: 150));
        expect(find.textContaining('disalin'), findsOneWidget);
        FloatingToast.dismiss();
        await tester.pump();

        // Merchant allocation card visible
        await tester.scrollUntilVisible(
          find.text('Sentra Sparepart HVAC'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Sentra Sparepart HVAC'), findsOneWidget);

        // Cek Status Pembayaran -> simulated check -> PAID -> PaymentSuccessView
        await scrollToAndTap(tester, find.text('Cek Status Pembayaran'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.textContaining('Memverifikasi'), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 1100));
        await tester.pump(const Duration(milliseconds: 300));

        final paidCheckout = controller.findCheckoutById('chk-201')!;
        expect(paidCheckout.paymentStatus, CheckoutPaymentStatus.paid);
        expect(
          controller.findOrderById('prd-ord-201')!.canonicalStatus,
          CanonicalOrderStatus.confirmed,
        );
        expect(find.byType(PaymentSuccessView), findsOneWidget);
        expect(find.byType(CountdownTimerPill), findsNothing);
        expect(find.text('Lunas'), findsOneWidget);
        expect(find.textContaining('CHK-2026-201'), findsWidgets);
        FloatingToast.dismiss();
        await tester.pump();

        // Open official receipt sheet
        await scrollToAndTap(tester, find.text('Lihat Kwitansi'));
        await tester.pumpAndSettle();
        expect(find.text('Kwitansi Pembayaran'), findsOneWidget);
        expect(
          find.text(CurrencyFormatter.formatIdr(157000)),
          findsWidgets,
        );
        await tester.tap(find.text('Tutup'));
        await tester.pumpAndSettle();

        // Navigate via Lihat Pesanan Saya
        await scrollToAndTap(tester, find.text('Lihat Pesanan Saya'));
        await tester.pumpAndSettle();
        expect(
          pushedRoutes,
          contains(RouteNames.productOrderDetail('prd-ord-201')),
        );
      },
    );

    testWidgets(
      'Batalkan Pesanan validates reason >= 5 chars and cancels checkout & orders',
      (tester) async {
        final controller = createSeededProductOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(
            tester,
            home: ProductPaymentScreen(
              paymentId: 'chk-201',
              productOrderController: controller,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));

        await scrollToAndTap(tester, find.text('Batalkan Pesanan'));
        await tester.pump(const Duration(milliseconds: 300));

        // Reason < 5 chars blocked
        await tester.enterText(find.byType(TextFormField).first, 'Hai');
        await tester.pump(const Duration(milliseconds: 100));
        await tapInSheet(tester, find.text('Konfirmasi Batalkan'));
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.textContaining('minimal 5 karakter'), findsOneWidget);
        expect(
          controller.findCheckoutById('chk-201')!.paymentStatus,
          CheckoutPaymentStatus.pending,
        );

        // Reason >= 5 chars succeeds
        await tester.enterText(
          find.byType(TextFormField).first,
          'Ingin ubah alamat pengiriman',
        );
        await tester.pump(const Duration(milliseconds: 100));
        await tapInSheet(tester, find.text('Konfirmasi Batalkan'));
        await tester.pump(const Duration(milliseconds: 300));

        final cancelled = controller.findCheckoutById('chk-201')!;
        expect(cancelled.paymentStatus, CheckoutPaymentStatus.cancelled);
        expect(cancelled.cancelReason, 'Ingin ubah alamat pengiriman');
        expect(
          controller.findOrderById('prd-ord-201')!.canonicalStatus,
          CanonicalOrderStatus.cancelled,
        );

        // Terminal cancelled view rendered without Lunas / instructions / timer
        expect(find.text('Lunas'), findsNothing);
        expect(find.byType(PaymentSuccessView), findsNothing);
        expect(find.byType(PaymentInstructionPanel), findsNothing);
        expect(find.byType(CountdownTimerPill), findsNothing);
        expect(
          find.textContaining('Ingin ubah alamat pengiriman'),
          findsWidgets,
        );
      },
    );

    testWidgets(
      'renders dedicated terminal views for EXPIRED (chk-exp-901), CANCELLED (chk-206), and FAILED (chk-fail-902) without Lunas or instructions',
      (tester) async {
        final controller = createSeededProductOrderController();
        addTearDown(controller.dispose);
        final pushedRoutes = <String>[];

        final cases = <(String, String, String?)>[
          ('chk-exp-901', 'Kedaluwarsa', null),
          ('chk-206', 'Dibatalkan', 'Salah pilih ukuran drat pipa'),
          (
            'chk-fail-902',
            'Pembayaran Gagal',
            'Otorisasi kanal pembayaran ditolak bank',
          ),
        ];

        for (final entry in cases) {
          await tester.pumpWidget(
            buildHarness(
              tester,
              pushedRoutes: pushedRoutes,
              home: ProductPaymentScreen(
                key: ValueKey('terminal_${entry.$1}'),
                paymentId: entry.$1,
                productOrderController: controller,
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));

          final badge = tester.widget<StatusBadge>(find.byType(StatusBadge));
          expect(badge.label, entry.$2);
          expect(badge.tone, StatusBadgeTone.error);
          if (entry.$3 != null) {
            expect(find.textContaining(entry.$3!), findsWidgets);
          }

          expect(find.text('Lunas'), findsNothing);
          expect(find.byType(PaymentSuccessView), findsNothing);
          expect(find.byType(PaymentInstructionPanel), findsNothing);
          expect(find.byType(CountdownTimerPill), findsNothing);
          expect(find.text('Kembali ke Pesanan'), findsOneWidget);
          expect(find.text('Belanja Ulang'), findsOneWidget);
        }

        await scrollToAndTap(tester, find.text('Belanja Ulang'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(pushedRoutes, contains(RouteNames.products));
      },
    );

    testWidgets(
      'disposes safely mid-verification with 0 pending timers and no exceptions',
      (tester) async {
        final controller = createSeededProductOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(
            tester,
            home: ProductPaymentScreen(
              paymentId: 'chk-201',
              productOrderController: controller,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 150));

        await scrollToAndTap(tester, find.text('Cek Status Pembayaran'));
        await tester.pump(const Duration(milliseconds: 200));

        await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
        await tester.pump(const Duration(seconds: 2));

        expect(tester.takeException(), isNull);
        expect(
          controller.findCheckoutById('chk-201')!.paymentStatus,
          CheckoutPaymentStatus.pending,
        );
      },
    );

    testWidgets(
      '360px + 1.3x textScaler Dark Mode zero-overflow across PENDING, PAID, and EXPIRED states',
      (tester) async {
        final controller = createSeededProductOrderController();
        addTearDown(controller.dispose);

        for (final id in ['chk-201', 'chk-202', 'chk-exp-901']) {
          await tester.pumpWidget(
            buildHarness(
              tester,
              theme: AppTheme.dark(),
              width: 360,
              height: 740,
              textScale: 1.3,
              home: ProductPaymentScreen(
                key: ValueKey('dark_$id'),
                paymentId: id,
                productOrderController: controller,
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
          expect(
            tester.takeException(),
            isNull,
            reason: 'Overflow on $id in Dark Mode 360px 1.3x',
          );
        }

        // Also verify receipt sheet at 360px + 1.3x Dark Mode on PAID chk-202
        await tester.pumpWidget(
          buildHarness(
            tester,
            theme: AppTheme.dark(),
            width: 360,
            height: 740,
            textScale: 1.3,
            home: ProductPaymentScreen(
              key: const ValueKey('dark_receipt_chk-202'),
              paymentId: 'chk-202',
              productOrderController: controller,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        await scrollToAndTap(tester, find.text('Lihat Kwitansi'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
