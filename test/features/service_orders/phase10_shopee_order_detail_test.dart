import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:servio_mobile/core/theme/app_colors.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/product_orders/controllers/product_order_controller.dart';
import 'package:servio_mobile/features/product_orders/screens/product_order_detail_screen.dart';
import 'package:servio_mobile/features/product_orders/widgets/pod_gallery_card.dart';
import 'package:servio_mobile/features/product_orders/widgets/product_order_actions_section.dart';
import 'package:servio_mobile/features/product_orders/widgets/product_order_info_sections.dart';
import 'package:servio_mobile/features/product_orders/widgets/product_order_status_stepper.dart';
import 'package:servio_mobile/features/product_orders/widgets/product_order_sticky_bar.dart';
import 'package:servio_mobile/features/product_orders/widgets/product_order_timeline_address_section.dart';
import 'package:servio_mobile/features/product_orders/widgets/shipment_manifest_timeline.dart';
import 'package:servio_mobile/features/service_orders/controllers/service_order_controller.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/screens/service_order_detail_screen.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_order_info_cards.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_order_sticky_bar.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_order_timeline_address_section.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_selected_detail_card.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_stage_banner.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_timeline_card.dart';
import 'package:servio_mobile/shared/layouts/focused_page_scaffold.dart';
import 'package:servio_mobile/shared/widgets/shopee_order_detail_cards.dart';

double _wcagContrastRatio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  Widget buildHarness(
    WidgetTester tester, {
    required Widget home,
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
        home: home,
      ),
    );
  }

  group('1. Order Jasa (05B) Shopee Vertical Order & Unified Card 1', () {
    testWidgets(
      'enforces exact vertical order Card1 -> Worker -> Layanan -> Diagnosa -> Bukti -> Pembayaran, unified Divider, and > Full Timeline sheet',
      (tester) async {
        final controller = ServiceOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(
            tester,
            width: 390,
            height: 4500,
            home: ServiceOrderDetailScreen(
              orderId: 'ord-109',
              serviceOrderController: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final card1Dy = tester
            .getTopLeft(find.byType(OrderTimelineAddressCard))
            .dy;
        final workerDy = tester.getTopLeft(find.byType(AssignedWorkerCard)).dy;
        final serviceDy = tester
            .getTopLeft(find.byType(ServiceSelectedDetailCard))
            .dy;
        final diagnosisDy = tester
            .getTopLeft(find.byType(DiagnosisSummaryCard))
            .dy;
        final proofDy = tester.getTopLeft(find.byType(WorkProofCard)).dy;
        final paymentDy = tester
            .getTopLeft(find.byType(PaymentBreakdownCard))
            .dy;

        expect(card1Dy, lessThan(workerDy));
        expect(workerDy, lessThan(serviceDy));
        expect(serviceDy, lessThan(diagnosisDy));
        expect(diagnosisDy, lessThan(proofDy));
        expect(proofDy, lessThan(paymentDy));

        // Unified Card 1: Active Timeline (>) + Divider + ServiceOrderAddressSection
        final card1Finder = find.byType(OrderTimelineAddressCard);
        final timelineTapFinder = find.descendant(
          of: card1Finder,
          matching: find.byKey(const Key('order_timeline_expand_tap')),
        );
        final dividerFinder = find.descendant(
          of: card1Finder,
          matching: find.byType(Divider),
        );
        final addressFinder = find.descendant(
          of: card1Finder,
          matching: find.byType(ServiceOrderAddressSection),
        );
        expect(timelineTapFinder, findsOneWidget);
        expect(dividerFinder, findsOneWidget);
        expect(addressFinder, findsOneWidget);
        expect(
          tester.getTopLeft(timelineTapFinder).dy,
          lessThan(tester.getTopLeft(dividerFinder).dy),
        );
        expect(
          tester.getTopLeft(dividerFinder).dy,
          lessThan(tester.getTopLeft(addressFinder).dy),
        );

        // Tap > opens Full Timeline BottomSheet with ServiceStageBanner + ServiceTimelineCard
        await tester.tap(timelineTapFinder);
        await tester.pumpAndSettle();
        expect(find.byType(ServiceStageBanner), findsOneWidget);
        expect(find.byType(ServiceTimelineCard), findsOneWidget);
        await tester.tap(find.byTooltip('Tutup'));
        await tester.pumpAndSettle();
      },
    );
  });

  group('2. Order Jasa (05B) Flush-Right Pricing & Sticky Bottom Bar', () {
    testWidgets(
      'PaymentBreakdownCard aligns all ShopeePriceRow values flush-right',
      (tester) async {
        final controller = ServiceOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(
            tester,
            width: 390,
            height: 4500,
            home: ServiceOrderDetailScreen(
              orderId: 'ord-109',
              serviceOrderController: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final paymentCard = find.byType(PaymentBreakdownCard);
        final cardRect = tester.getRect(paymentCard);
        final priceRows = find.descendant(
          of: paymentCard,
          matching: find.byType(ShopeePriceRow),
        );
        expect(priceRows, findsAtLeastNWidgets(4));

        for (final row in tester.widgetList<ShopeePriceRow>(priceRows)) {
          if (!row.isTabular) continue;
          final rowFinder = find.byWidget(row);
          final valueTextFinder = find.descendant(
            of: rowFinder,
            matching: find.byWidgetPredicate(
              (w) => w is Text && w.textAlign == TextAlign.end,
            ),
          );
          expect(valueTextFinder, findsOneWidget);
          final priceRect = tester.getRect(valueTextFinder);
          expect(
            priceRect.right,
            greaterThanOrEqualTo(cardRect.right - 32),
            reason: 'Row "${row.label}" value "${row.value}" not flush right',
          );
          expect(
            priceRect.center.dx,
            greaterThan(cardRect.center.dx),
            reason: 'Row "${row.label}" value "${row.value}" not on right half',
          );
        }
      },
    );

    testWidgets(
      'ServiceOrderStickyBar is pinned in bottomBar (>= 48dp, visible without scrolling) across statuses',
      (tester) async {
        final controller = ServiceOrderController();
        addTearDown(controller.dispose);

        final cases = <({String orderId, List<String> expectedLabels})>[
          (
            orderId: 'ord-105',
            expectedLabels: ['Bayar Sekarang', 'Batalkan Pesanan'],
          ),
          (
            orderId: 'ord-104',
            expectedLabels: ['Lacak Teknisi', 'Batalkan'],
          ),
          (
            orderId: 'ord-108',
            expectedLabels: ['Tinjau Diagnosa', 'Ubah Sparepart'],
          ),
          (
            orderId: 'ord-109',
            expectedLabels: ['Pekerjaan Telah Selesai', 'Lihat Bukti'],
          ),
          (
            orderId: 'ord-102',
            expectedLabels: ['Beri Ulasan', 'Ajukan Klaim Garansi'],
          ),
          (
            orderId: 'ord-103',
            expectedLabels: ['Lanjutkan Perbaikan', 'Cek Saldo S-Pay'],
          ),
        ];

        for (final item in cases) {
          await tester.pumpWidget(
            buildHarness(
              tester,
              width: 390,
              height: 844,
              home: ServiceOrderDetailScreen(
                key: ValueKey('sticky-${item.orderId}'),
                orderId: item.orderId,
                serviceOrderController: controller,
              ),
            ),
          );
          await tester.pumpAndSettle();

          final stickyFinder = find.byType(ServiceOrderStickyBar);
          expect(stickyFinder, findsOneWidget);
          final stickyRect = tester.getRect(stickyFinder);
          expect(stickyRect.height, greaterThanOrEqualTo(48));
          expect(stickyRect.bottom, lessThanOrEqualTo(844));
          expect(stickyRect.top, greaterThanOrEqualTo(700));

          for (final label in item.expectedLabels) {
            expect(
              find.descendant(of: stickyFinder, matching: find.text(label)),
              findsOneWidget,
              reason: 'Missing "$label" in sticky bar for ${item.orderId}',
            );
          }
        }

        // Also explicitly verify visitClosed maps to Pekerjaan Telah Selesai + Lihat Bukti
        final visitClosedOrder = controller
            .findOrderById('ord-109')!
            .copyWith(subStatus: ServiceOrderSubStatus.visitClosed);
        await tester.pumpWidget(
          buildHarness(
            tester,
            width: 390,
            height: 844,
            home: FocusedPageScaffold(
              title: visitClosedOrder.orderNumber,
              bottomBar: ServiceOrderStickyBar(
                order: visitClosedOrder,
                onAction: (_) {},
              ),
              body: const SizedBox.expand(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final visitSticky = find.byType(ServiceOrderStickyBar);
        expect(tester.getRect(visitSticky).height, greaterThanOrEqualTo(48));
        expect(
          find.descendant(
            of: visitSticky,
            matching: find.text('Pekerjaan Telah Selesai'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: visitSticky, matching: find.text('Lihat Bukti')),
          findsOneWidget,
        );
      },
    );
  });

  group('3. Order Barang (05A) Shopee Vertical Order & Unified Card 1', () {
    testWidgets(
      'enforces exact vertical order Card1 -> POD -> Items -> FeeBreakdown -> Actions, unified Divider, and > Full Timeline sheet',
      (tester) async {
        final controller = ProductOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(
            tester,
            width: 390,
            height: 2600,
            home: ProductOrderDetailScreen(
              orderId: 'prd-ord-204',
              productOrderController: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final card1Dy = tester
            .getTopLeft(find.byType(OrderTimelineAddressCard))
            .dy;
        final podDy = tester.getTopLeft(find.byType(PodGalleryCard)).dy;
        final itemsDy = tester
            .getTopLeft(find.byType(ProductOrderItemsCard))
            .dy;
        final feeDy = tester
            .getTopLeft(find.byType(ProductOrderFeeBreakdownCard))
            .dy;
        final actionsDy = tester
            .getTopLeft(find.byType(ProductOrderActionsSection))
            .dy;

        expect(card1Dy, lessThan(podDy));
        expect(podDy, lessThan(itemsDy));
        expect(itemsDy, lessThan(feeDy));
        expect(feeDy, lessThan(actionsDy));

        // Unified Card 1: active status + contextual POD extra + Divider + ProductOrderAddressSection
        final card1Finder = find.byType(OrderTimelineAddressCard);
        final timelineTapFinder = find.descendant(
          of: card1Finder,
          matching: find.byKey(const Key('order_timeline_expand_tap')),
        );
        final extrasFinder = find.descendant(
          of: card1Finder,
          matching: find.byType(ProductOrderStatusExtras),
        );
        final dividerFinder = find.descendant(
          of: card1Finder,
          matching: find.byType(Divider),
        );
        final addressFinder = find.descendant(
          of: card1Finder,
          matching: find.byType(ProductOrderAddressSection),
        );
        expect(timelineTapFinder, findsOneWidget);
        expect(extrasFinder, findsOneWidget);
        expect(dividerFinder, findsOneWidget);
        expect(addressFinder, findsOneWidget);
        expect(
          tester.getTopLeft(timelineTapFinder).dy,
          lessThan(tester.getTopLeft(dividerFinder).dy),
        );
        expect(
          tester.getTopLeft(dividerFinder).dy,
          lessThan(tester.getTopLeft(addressFinder).dy),
        );

        // Tap > opens Full Timeline sheet with ProductOrderStatusStepper + ShipmentManifestTimeline
        await tester.tap(timelineTapFinder);
        await tester.pumpAndSettle();
        expect(find.byType(ProductOrderStatusStepper), findsOneWidget);
        expect(find.byType(ShipmentManifestTimeline), findsOneWidget);
        await tester.tap(find.byTooltip('Tutup'));
        await tester.pumpAndSettle();
      },
    );
  });

  group('4. Order Barang (05A) Flush-Right Pricing & Sticky Bottom Bar', () {
    testWidgets(
      'ProductOrderFeeBreakdownCard and ProductOrderItemsCard align prices flush-right',
      (tester) async {
        final controller = ProductOrderController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(
            tester,
            width: 390,
            height: 2600,
            home: ProductOrderDetailScreen(
              orderId: 'prd-ord-204',
              productOrderController: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Check ProductOrderItemsCard line total flush-right
        final itemsCard = find.byType(ProductOrderItemsCard);
        final itemsCardRect = tester.getRect(itemsCard);
        final lineTotals = find.descendant(
          of: itemsCard,
          matching: find.byWidgetPredicate(
            (w) => w is Text && w.textAlign == TextAlign.end,
          ),
        );
        expect(lineTotals, findsWidgets);
        for (final el in lineTotals.evaluate()) {
          final rect = tester.getRect(find.byWidget(el.widget));
          expect(rect.right, greaterThanOrEqualTo(itemsCardRect.right - 32));
          expect(rect.left, greaterThan(itemsCardRect.center.dx));
        }

        // Check ProductOrderFeeBreakdownCard ShopeePriceRow values flush-right
        final feeCard = find.byType(ProductOrderFeeBreakdownCard);
        final feeCardRect = tester.getRect(feeCard);
        final priceRows = find.descendant(
          of: feeCard,
          matching: find.byType(ShopeePriceRow),
        );
        expect(priceRows, findsAtLeastNWidgets(5));

        for (final row in tester.widgetList<ShopeePriceRow>(priceRows)) {
          if (!row.isTabular) continue;
          final rowFinder = find.byWidget(row);
          final valueTextFinder = find.descendant(
            of: rowFinder,
            matching: find.byWidgetPredicate(
              (w) => w is Text && w.textAlign == TextAlign.end,
            ),
          );
          expect(valueTextFinder, findsOneWidget);
          final priceRect = tester.getRect(valueTextFinder);
          expect(
            priceRect.right,
            greaterThanOrEqualTo(feeCardRect.right - 32),
            reason: 'Row "${row.label}" value "${row.value}" not flush right',
          );
          expect(
            priceRect.left,
            greaterThan(feeCardRect.center.dx),
            reason: 'Row "${row.label}" value "${row.value}" not on right half',
          );
        }
      },
    );

    testWidgets(
      'ProductOrderStickyBar is pinned in bottomBar (>= 48dp, visible without scrolling) across statuses',
      (tester) async {
        final controller = ProductOrderController();
        addTearDown(controller.dispose);

        final cases = <({String orderId, List<String> expectedLabels})>[
          (
            orderId: 'prd-ord-201',
            expectedLabels: ['Bayar Sekarang', 'Batalkan Checkout'],
          ),
          (
            orderId: 'prd-ord-203',
            expectedLabels: ['Lacak Pengiriman', 'Chat Toko'],
          ),
          (
            orderId: 'prd-ord-204',
            expectedLabels: ['Konfirmasi Pesanan Diterima', 'Komplain / Retur'],
          ),
          (
            orderId: 'prd-ord-207',
            expectedLabels: ['Beli Lagi', 'Beri Ulasan'],
          ),
          (
            orderId: 'prd-ord-206',
            expectedLabels: ['Beli Lagi', 'Cek Saldo S-Pay'],
          ),
        ];

        for (final item in cases) {
          await tester.pumpWidget(
            buildHarness(
              tester,
              width: 390,
              height: 844,
              home: ProductOrderDetailScreen(
                key: ValueKey('prd-sticky-${item.orderId}'),
                orderId: item.orderId,
                productOrderController: controller,
              ),
            ),
          );
          await tester.pumpAndSettle();

          final stickyFinder = find.byType(ProductOrderStickyBar);
          expect(stickyFinder, findsOneWidget);
          final stickyRect = tester.getRect(stickyFinder);
          expect(stickyRect.height, greaterThanOrEqualTo(48));
          expect(stickyRect.bottom, lessThanOrEqualTo(844));
          expect(stickyRect.top, greaterThanOrEqualTo(700));

          for (final label in item.expectedLabels) {
            expect(
              find.descendant(of: stickyFinder, matching: find.text(label)),
              findsOneWidget,
              reason: 'Missing "$label" in sticky bar for ${item.orderId}',
            );
          }
        }
      },
    );
  });

  group('5. Dark Mode WCAG AA & 360px + 1.3x Zero Overflow', () {
    testWidgets(
      '05B & 05A detail screens and Full Timeline sheets render with zero overflow in Light & Dark at 360x780 1.3x',
      (tester) async {
        final serviceController = ServiceOrderController();
        final productController = ProductOrderController();
        addTearDown(() {
          serviceController.dispose();
          productController.dispose();
        });

        for (final theme in [AppTheme.light(), AppTheme.dark()]) {
          for (final id in const ['ord-108', 'ord-109', 'ord-103']) {
            await tester.pumpWidget(
              buildHarness(
                tester,
                width: 360,
                height: 780,
                textScale: 1.3,
                theme: theme,
                home: ServiceOrderDetailScreen(
                  key: ValueKey('ov-05b-${theme.brightness}-$id'),
                  orderId: id,
                  serviceOrderController: serviceController,
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            await tester.tap(find.byKey(const Key('order_timeline_expand_tap')));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            await tester.tap(find.byTooltip('Tutup'));
            await tester.pumpAndSettle();
          }

          for (final id in const ['prd-ord-201', 'prd-ord-204', 'prd-ord-206']) {
            await tester.pumpWidget(
              buildHarness(
                tester,
                width: 360,
                height: 780,
                textScale: 1.3,
                theme: theme,
                home: ProductOrderDetailScreen(
                  key: ValueKey('ov-05a-${theme.brightness}-$id'),
                  orderId: id,
                  productOrderController: productController,
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            await tester.tap(find.byKey(const Key('order_timeline_expand_tap')));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            await tester.tap(find.byTooltip('Tutup'));
            await tester.pumpAndSettle();
          }
        }
      },
    );

    testWidgets(
      'Dark Mode WCAG AA contrast >= 4.5:1 on ServiceStageBanner, ServiceTimelineCard, and ProductOrderStatusStepper dots',
      (tester) async {
        final serviceController = ServiceOrderController();
        final productController = ProductOrderController();
        addTearDown(() {
          serviceController.dispose();
          productController.dispose();
        });

        // Verify token-level contrastOn(fill) >= 4.5:1 in Dark Mode
        const dark = ServioColorTokens.dark;
        for (final fill in [
          dark.success,
          dark.primary,
          dark.primaryBright,
          dark.error,
        ]) {
          final ink = dark.contrastOn(fill);
          expect(
            _wcagContrastRatio(ink, fill),
            greaterThanOrEqualTo(4.5),
            reason: 'Dark contrastOn failed WCAG AA for $fill',
          );
        }

        // Verify live rendered widget dot/text colors in ServiceStageBanner & ServiceTimelineCard (Dark Mode)
        await tester.pumpWidget(
          buildHarness(
            tester,
            width: 390,
            height: 844,
            theme: AppTheme.dark(),
            home: ServiceOrderDetailScreen(
              orderId: 'ord-109',
              serviceOrderController: serviceController,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('order_timeline_expand_tap')));
        await tester.pumpAndSettle();

        // Check ServiceStageBanner check icons inside done circles
        final bannerChecks = find.descendant(
          of: find.byType(ServiceStageBanner),
          matching: find.byIcon(PhosphorIconsBold.check),
        );
        expect(bannerChecks, findsWidgets);
        for (final icon in tester.widgetList<Icon>(bannerChecks)) {
          expect(
            _wcagContrastRatio(icon.color!, dark.success),
            greaterThanOrEqualTo(4.5),
          );
        }

        // Check ServiceTimelineCard check icons inside completed step dots
        final timelineChecks = find.descendant(
          of: find.byType(ServiceTimelineCard),
          matching: find.byIcon(PhosphorIconsBold.check),
        );
        expect(timelineChecks, findsWidgets);
        for (final icon in tester.widgetList<Icon>(timelineChecks)) {
          expect(
            _wcagContrastRatio(icon.color!, dark.success),
            greaterThanOrEqualTo(4.5),
          );
        }

        await tester.tap(find.byTooltip('Tutup'));
        await tester.pumpAndSettle();

        // Verify live rendered ProductOrderStatusStepper dots in Dark Mode
        await tester.pumpWidget(
          buildHarness(
            tester,
            width: 390,
            height: 844,
            theme: AppTheme.dark(),
            home: ProductOrderDetailScreen(
              orderId: 'prd-ord-204',
              productOrderController: productController,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('order_timeline_expand_tap')));
        await tester.pumpAndSettle();

        final stepperChecks = find.descendant(
          of: find.byType(ProductOrderStatusStepper),
          matching: find.byIcon(PhosphorIconsBold.check),
        );
        expect(stepperChecks, findsWidgets);
        for (final icon in tester.widgetList<Icon>(stepperChecks)) {
          expect(
            _wcagContrastRatio(icon.color!, dark.success),
            greaterThanOrEqualTo(4.5),
          );
        }

        final stepperActiveDot = find.descendant(
          of: find.byType(ProductOrderStatusStepper),
          matching: find.byIcon(PhosphorIconsFill.circle),
        );
        expect(stepperActiveDot, findsOneWidget);
        final activeIcon = tester.widget<Icon>(stepperActiveDot);
        expect(
          _wcagContrastRatio(activeIcon.color!, dark.primary),
          greaterThanOrEqualTo(4.5),
        );
      },
    );
  });
}
