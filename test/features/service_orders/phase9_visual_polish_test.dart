import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/app_colors.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/data/mock/mock_ai_diagnosis.dart';
import 'package:servio_mobile/features/after_sales/controllers/after_sales_controller.dart';
import 'package:servio_mobile/features/after_sales/screens/warranties_hub_screen.dart';
import 'package:servio_mobile/features/ai_diagnosis/controllers/ai_diagnosis_controller.dart';
import 'package:servio_mobile/features/ai_diagnosis/screens/ai_discovery_tab.dart';
import 'package:servio_mobile/features/ai_diagnosis/widgets/ai_header_bar.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/service_orders/controllers/service_order_controller.dart';
import 'package:servio_mobile/features/service_orders/models/product_order_summary_model.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/screens/orders_hub_tab.dart';
import 'package:servio_mobile/features/service_orders/widgets/order_mini_progress_bar.dart';
import 'package:servio_mobile/features/service_orders/widgets/order_status_tabs.dart';
import 'package:servio_mobile/features/service_orders/widgets/product_order_card.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_order_card.dart';
import 'package:servio_mobile/features/spay/controllers/spay_wallet_controller.dart';
import 'package:servio_mobile/features/spay/widgets/spay_balance_hero_card.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:servio_mobile/shared/widgets/status_badge.dart';

Widget _wrapViewport({
  required WidgetTester tester,
  required Widget child,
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
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(FloatingToast.dismiss);

  group('Phase 9 Task 6 - Orders Cards, Stepper & Domain Switcher', () {
    testWidgets(
      'ServiceOrderCard & ProductOrderCard render OrderMiniProgressBar, semantic icon well, and full status-tinted border',
      (tester) async {
        final controller = ServiceOrderController();
        addTearDown(controller.dispose);

        final serviceInProgress = controller.orders.firstWhere(
          (o) => o.mainStatus == ServiceOrderMainStatus.inProgress,
        );
        final serviceCompleted = controller.orders.firstWhere(
          (o) => o.mainStatus == ServiceOrderMainStatus.completed,
        );
        final productShipping = controller.productOrders.firstWhere(
          (o) => o.status == ProductOrderStatus.dikirim,
        );
        final productCancelled = controller.productOrders.firstWhere(
          (o) => o.status == ProductOrderStatus.batal,
        );

        await tester.pumpWidget(
          _wrapViewport(
            tester: tester,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ServiceOrderCard(order: serviceInProgress),
                  const SizedBox(height: 12),
                  ServiceOrderCard(order: serviceCompleted),
                  const SizedBox(height: 12),
                  ProductOrderCard(order: productShipping),
                  const SizedBox(height: 12),
                  ProductOrderCard(order: productCancelled),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Shared OrderMiniProgressBar exists with deterministic ValueKey per order
        final svcProgressFinder = find.byKey(
          ValueKey('order_mini_progress_${serviceInProgress.id}'),
        );
        final svcDoneFinder = find.byKey(
          ValueKey('order_mini_progress_${serviceCompleted.id}'),
        );
        final prdProgressFinder = find.byKey(
          ValueKey('order_mini_progress_${productShipping.id}'),
        );
        final prdCancelFinder = find.byKey(
          ValueKey('order_mini_progress_${productCancelled.id}'),
        );

        expect(svcProgressFinder, findsOneWidget);
        expect(svcDoneFinder, findsOneWidget);
        expect(prdProgressFinder, findsOneWidget);
        expect(prdCancelFinder, findsOneWidget);

        final svcProgress = tester.widget<OrderMiniProgressBar>(
          svcProgressFinder,
        );
        expect(svcProgress.currentStep, 3);
        expect(svcProgress.labels, const [
          'Order',
          'Teknisi',
          'Proses',
          'Tuntas',
        ]);
        expect(svcProgress.isCancelled, isFalse);

        final svcDoneProgress = tester.widget<OrderMiniProgressBar>(
          svcDoneFinder,
        );
        expect(svcDoneProgress.currentStep, 4);

        final prdProgress = tester.widget<OrderMiniProgressBar>(
          prdProgressFinder,
        );
        expect(prdProgress.currentStep, 3);
        expect(prdProgress.labels, const [
          'Order',
          'Kemas',
          'Kirim',
          'Tuntas',
        ]);

        final prdCancelProgress = tester.widget<OrderMiniProgressBar>(
          prdCancelFinder,
        );
        expect(prdCancelProgress.isCancelled, isTrue);

        // Verify full-perimeter status-tinted border on completed ServiceOrderCard (not uniform gray)
        final completedCardContainer = tester
            .widgetList<Container>(
              find.descendant(
                of: find.byWidgetPredicate(
                  (w) => w is ServiceOrderCard && w.order.id == serviceCompleted.id,
                ),
                matching: find.byType(Container),
              ),
            )
            .first;
        final cardDecoration =
            completedCardContainer.decoration as BoxDecoration?;
        final successPalette = StatusBadge.resolveToneColors(
          ServioColorTokens.light,
          StatusBadgeTone.success,
        );
        expect(
          cardDecoration?.border,
          Border.all(color: successPalette.foreground.withValues(alpha: 0.22)),
        );
      },
    );

    testWidgets(
      'OrdersHubTab gives distinct ServioDomainPalette active tints to Jasa vs Barang',
      (tester) async {
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final controller = ServiceOrderController();
        addTearDown(() {
          session.dispose();
          controller.dispose();
        });

        await tester.pumpWidget(
          _wrapViewport(
            tester: tester,
            child: OrdersHubTab(
              session: session,
              serviceOrderController: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final repairPalette = ServioDomainPalette.resolve(
          ServioColorTokens.light,
          'repair',
        );
        final maintPalette = ServioDomainPalette.resolve(
          ServioColorTokens.light,
          'maintenance',
        );

        final serviceInk = tester.widget<Ink>(
          find.descendant(
            of: find.byKey(const ValueKey('orders_domain_service')),
            matching: find.byType(Ink),
          ),
        );
        final serviceDec = serviceInk.decoration as BoxDecoration;
        expect(serviceDec.color, repairPalette.background);

        await tester.tap(find.byKey(const ValueKey('orders_domain_product')));
        await tester.pumpAndSettle();

        final productInk = tester.widget<Ink>(
          find.descendant(
            of: find.byKey(const ValueKey('orders_domain_product')),
            matching: find.byType(Ink),
          ),
        );
        final productDec = productInk.decoration as BoxDecoration;
        expect(productDec.color, maintPalette.background);
        expect(productDec.color, isNot(equals(serviceDec.color)));
      },
    );
  });

  group('Phase 9 Task 6 - AI Studio Gradient, S-Pay Hero & Warranties Anchor', () {
    testWidgets(
      'AiHeaderBar uses aiStudioGradient and AiDiscoveryTab renders multi-hue topic chips',
      (tester) async {
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final controller = AiDiagnosisController(thinkingDelay: Duration.zero);
        addTearDown(() {
          session.dispose();
          controller.dispose();
        });

        await tester.pumpWidget(
          _wrapViewport(
            tester: tester,
            child: AiDiscoveryTab(session: session, controller: controller),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AiHeaderBar), findsOneWidget);
        expect(find.text('Tanya AI Servio'), findsOneWidget);
        expect(find.text('Model AI Siap'), findsOneWidget);
        expect(find.text('Konsultasi Baru'), findsOneWidget);

        final headerContainer = tester.widget<Container>(
          find.byKey(const ValueKey('ai_studio_gradient_header')),
        );
        final headerDec = headerContainer.decoration as BoxDecoration;
        expect(headerDec.gradient, ServioColorTokens.aiStudioGradient);

        // Quick symptom chips use distinct ServioDomainPalette fills
        final chip0Finder = find.byKey(const ValueKey('ai_quick_chip_0'));
        final chip1Finder = find.byKey(const ValueKey('ai_quick_chip_1'));
        expect(find.text(MockAiDiagnosis.quickSymptomChips[0]), findsOneWidget);
        final chip0Ink = tester.widget<Ink>(
          find.descendant(
            of: chip0Finder,
            matching: find.byType(Ink),
          ),
        );
        await tester.scrollUntilVisible(
          chip1Finder,
          120,
          scrollable: find.descendant(
            of: find.byType(ListView).first,
            matching: find.byType(Scrollable),
          ),
        );
        await tester.pumpAndSettle();
        final chip1Ink = tester.widget<Ink>(
          find.descendant(
            of: chip1Finder,
            matching: find.byType(Ink),
          ),
        );
        final chip0Color = (chip0Ink.decoration as BoxDecoration).color;
        final chip1Color = (chip1Ink.decoration as BoxDecoration).color;
        expect(
          chip0Color,
          ServioDomainPalette.resolve(ServioColorTokens.light, 'ac').background,
        );
        expect(
          chip1Color,
          ServioDomainPalette.resolve(
            ServioColorTokens.light,
            'listrik',
          ).background,
        );
        expect(chip0Color, isNot(equals(chip1Color)));
      },
    );

    testWidgets(
      'SPayBalanceHeroCard applies spayGradient, frosted inner container, and preserves controls',
      (tester) async {
        var hidden = false;
        var withdrawTapped = false;

        await tester.pumpWidget(
          _wrapViewport(
            tester: tester,
            child: StatefulBuilder(
              builder: (context, setState) => SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: SPayBalanceHeroCard(
                  availableBalance: 285000,
                  pendingRefundTotal: 150000,
                  withdrawalLocked: 50000,
                  hasVerifiedBank: true,
                  isBalanceHidden: hidden,
                  onToggleHidden: () => setState(() => hidden = !hidden),
                  onWithdrawTap: () => withdrawTapped = true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final heroContainer = tester.widget<Container>(
          find.byKey(const ValueKey('spay_hero_gradient_card')),
        );
        final heroDec = heroContainer.decoration as BoxDecoration;
        expect(heroDec.gradient, ServioColorTokens.spayGradient);

        expect(find.text('Escrow Terproteksi'), findsOneWidget);
        expect(find.text('REFUND ONLY'), findsOneWidget);
        expect(find.text('Rp 285.000'), findsWidgets);

        await tester.tap(find.byTooltip('Sembunyikan saldo'));
        await tester.pumpAndSettle();
        expect(find.text('Rp ••••••'), findsOneWidget);

        await tester.tap(find.text('Tarik ke Rekening Bank'));
        await tester.pumpAndSettle();
        expect(withdrawTapped, isTrue);
      },
    );

    testWidgets(
      'WarrantiesHubScreen displays Proteksi Escrow & Garansi anchor strip below tabs',
      (tester) async {
        final spay = SPayWalletController();
        final controller = AfterSalesController(spayWalletController: spay);
        addTearDown(() {
          controller.dispose();
          spay.dispose();
        });

        await tester.pumpWidget(
          _wrapViewport(
            tester: tester,
            child: WarrantiesHubScreen(controller: controller),
          ),
        );
        await tester.pumpAndSettle();

        final stripFinder = find.byKey(
          const ValueKey('warranty_protection_anchor_strip'),
        );
        expect(stripFinder, findsOneWidget);
        expect(
          find.textContaining('Proteksi Escrow & Garansi'),
          findsOneWidget,
        );
        expect(find.text('SLA 72 Jam'), findsOneWidget);

        final stripContainer = tester.widget<Container>(stripFinder);
        final stripDec = stripContainer.decoration as BoxDecoration;
        expect(
          stripDec.color,
          ServioDomainPalette.resolve(
            ServioColorTokens.light,
            'cleaning',
          ).background,
        );
      },
    );
  });

  group('Phase 9 Task 6 - 360px + 1.3x Light & Dark Mode Zero Overflow', () {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      final label = mode == ThemeMode.dark ? 'Dark' : 'Light';

      testWidgets(
        'OrdersHubTab, AiDiscoveryTab, SPayBalanceHeroCard & WarrantiesHubScreen have zero overflow at 360px 1.3x ($label)',
        (tester) async {
          final theme =
              mode == ThemeMode.dark ? AppTheme.dark() : AppTheme.light();
          final session = AppSessionController();
          await session.loginDemoRole(ServioRole.customer);
          final orderController = ServiceOrderController();
          final aiController = AiDiagnosisController(
            thinkingDelay: Duration.zero,
          );
          final spay = SPayWalletController();
          final afterSales = AfterSalesController(spayWalletController: spay);
          addTearDown(() {
            session.dispose();
            orderController.dispose();
            aiController.dispose();
            afterSales.dispose();
            spay.dispose();
          });

          // 1. OrdersHubTab (Service & Product)
          await tester.pumpWidget(
            _wrapViewport(
              tester: tester,
              theme: theme,
              width: 360,
              textScale: 1.3,
              child: OrdersHubTab(
                session: session,
                serviceOrderController: orderController,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          await tester.tap(find.byKey(const ValueKey('orders_domain_product')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // 2. AiDiscoveryTab
          await tester.pumpWidget(
            _wrapViewport(
              tester: tester,
              theme: theme,
              width: 360,
              textScale: 1.3,
              child: AiDiscoveryTab(
                session: session,
                controller: aiController,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // 3. SPayBalanceHeroCard
          await tester.pumpWidget(
            _wrapViewport(
              tester: tester,
              theme: theme,
              width: 360,
              textScale: 1.3,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: SPayBalanceHeroCard(
                  availableBalance: 285000,
                  pendingRefundTotal: 150000,
                  withdrawalLocked: 50000,
                  hasVerifiedBank: true,
                  isBalanceHidden: false,
                  onToggleHidden: () {},
                  onWithdrawTap: () {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // 4. WarrantiesHubScreen
          await tester.pumpWidget(
            _wrapViewport(
              tester: tester,
              theme: theme,
              width: 360,
              textScale: 1.3,
              child: WarrantiesHubScreen(controller: afterSales),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('Phase 9 Task 6 - Dark Mode WCAG AA Contrast Regression', () {
    double contrastRatio(Color a, Color b) {
      final l1 = a.computeLuminance();
      final l2 = b.computeLuminance();
      final bright = math.max(l1, l2);
      final dark = math.min(l1, l2);
      return (bright + 0.05) / (dark + 0.05);
    }

    testWidgets(
      'OrderStatusTabs uses dark foreground (colors.background) on light solid pills in Dark Mode and preserves onPrimary in Light Mode',
      (tester) async {
        for (final domain in [OrderHubDomain.product, OrderHubDomain.service]) {
          await tester.pumpWidget(
            _wrapViewport(
              tester: tester,
              theme: AppTheme.dark(),
              child: OrderStatusTabs(
                domain: domain,
                onDomainChanged: (_) {},
                serviceTotalCount: 9,
                productTotalCount: 7,
                activeServiceTab: ServiceOrderHubTab.penilaian,
                onServiceTabChanged: (_) {},
                serviceTabCounts: {
                  for (final t in ServiceOrderHubTab.values) t: 2,
                },
                activeProductTab: ProductOrderStatus.penilaian,
                onProductTabChanged: (_) {},
                productTabCounts: {
                  for (final t in ProductOrderStatus.values) t: 2,
                },
                reviewSubFilter: OrderReviewSubFilter.all,
                onReviewSubFilterChanged: (_) {},
                reviewSubFilterCounts: const {
                  OrderReviewSubFilter.all: 4,
                  OrderReviewSubFilter.unreviewed: 2,
                  OrderReviewSubFilter.reviewed: 2,
                },
              ),
            ),
          );
          await tester.pumpAndSettle();

          final expectedAccent = ServioDomainPalette.resolve(
            ServioColorTokens.dark,
            domain == OrderHubDomain.service ? 'repair' : 'maintenance',
          ).foreground;

          // Sub-filter pill ('Semua' + count '4') on solid activeColor
          final semuaText = tester.widget<Text>(find.text('Semua'));
          final countText = tester.widget<Text>(find.text('4'));
          expect(semuaText.style?.color, ServioColorTokens.dark.background);
          expect(countText.style?.color, ServioColorTokens.dark.background);
          expect(
            semuaText.style?.color,
            isNot(equals(ServioColorTokens.onPrimary)),
          );
          expect(
            contrastRatio(semuaText.style!.color!, expectedAccent),
            greaterThanOrEqualTo(4.5),
          );

          // Domain toggle _TabularCountPill on solid activeColor
          final domainKey = ValueKey(
            domain == OrderHubDomain.service
                ? 'orders_domain_service'
                : 'orders_domain_product',
          );
          final domainCount = tester.widget<Text>(
            find.descendant(
              of: find.byKey(domainKey),
              matching: find.text(
                domain == OrderHubDomain.service ? '9' : '7',
              ),
            ),
          );
          expect(domainCount.style?.color, ServioColorTokens.dark.background);
          expect(
            contrastRatio(domainCount.style!.color!, expectedAccent),
            greaterThanOrEqualTo(4.5),
          );
        }

        // Light Mode keeps crisp ServioColorTokens.onPrimary on dark domain fills
        await tester.pumpWidget(
          _wrapViewport(
            tester: tester,
            theme: AppTheme.light(),
            child: OrderStatusTabs(
              domain: OrderHubDomain.product,
              onDomainChanged: (_) {},
              serviceTotalCount: 9,
              productTotalCount: 7,
              activeServiceTab: ServiceOrderHubTab.penilaian,
              onServiceTabChanged: (_) {},
              serviceTabCounts: {
                for (final t in ServiceOrderHubTab.values) t: 2,
              },
              activeProductTab: ProductOrderStatus.penilaian,
              onProductTabChanged: (_) {},
              productTabCounts: {
                for (final t in ProductOrderStatus.values) t: 2,
              },
              reviewSubFilter: OrderReviewSubFilter.all,
              onReviewSubFilterChanged: (_) {},
              reviewSubFilterCounts: const {
                OrderReviewSubFilter.all: 4,
                OrderReviewSubFilter.unreviewed: 2,
                OrderReviewSubFilter.reviewed: 2,
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        final lightMaintAccent = ServioDomainPalette.resolve(
          ServioColorTokens.light,
          'maintenance',
        ).foreground;
        final lightSemuaText = tester.widget<Text>(find.text('Semua'));
        expect(lightSemuaText.style?.color, ServioColorTokens.onPrimary);
        expect(
          contrastRatio(lightSemuaText.style!.color!, lightMaintAccent),
          greaterThanOrEqualTo(4.5),
        );
      },
    );

    testWidgets(
      'OrderMiniProgressBar completed dot checkmark uses dark foreground on warning and success accents in Dark Mode',
      (tester) async {
        final warningAccent = StatusBadge.resolveToneColors(
          ServioColorTokens.dark,
          StatusBadgeTone.warning,
        ).foreground;
        final successAccent = StatusBadge.resolveToneColors(
          ServioColorTokens.dark,
          StatusBadgeTone.success,
        ).foreground;

        await tester.pumpWidget(
          _wrapViewport(
            tester: tester,
            theme: AppTheme.dark(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                OrderMiniProgressBar(
                  key: const ValueKey('progress_warning_dark'),
                  currentStep: 4,
                  labels: const ['Order', 'Kemas', 'Kirim', 'Tuntas'],
                  accentColor: warningAccent,
                ),
                const SizedBox(height: 12),
                OrderMiniProgressBar(
                  key: const ValueKey('progress_success_dark'),
                  currentStep: 4,
                  labels: const ['Order', 'Teknisi', 'Proses', 'Tuntas'],
                  accentColor: successAccent,
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        for (final entry in [
          (key: 'progress_warning_dark', accent: warningAccent),
          (key: 'progress_success_dark', accent: successAccent),
        ]) {
          final checkIcons = tester.widgetList<Icon>(
            find.descendant(
              of: find.byKey(ValueKey(entry.key)),
              matching: find.byIcon(PhosphorIconsBold.check),
            ),
          );
          expect(checkIcons, hasLength(4));
          for (final icon in checkIcons) {
            expect(icon.color, ServioColorTokens.dark.background);
            expect(icon.color, isNot(equals(ServioColorTokens.onPrimary)));
            expect(
              contrastRatio(icon.color!, entry.accent),
              greaterThanOrEqualTo(4.5),
            );
          }
        }
      },
    );
  });
}
