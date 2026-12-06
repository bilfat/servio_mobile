import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:servio_mobile/core/router/route_guards.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/theme/app_colors.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/shared/layouts/customer_shell_scaffold.dart';
import 'package:servio_mobile/shared/layouts/focused_page_scaffold.dart';
import 'package:servio_mobile/shared/widgets/fly_to_cart_overlay.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _contrastRatio(Color foreground, Color background, Color canvas) {
  final bg = Color.alphaBlend(background, canvas);
  final fg = Color.alphaBlend(foreground, bg);
  final l1 = fg.computeLuminance();
  final l2 = bg.computeLuminance();
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  group('ServioColorTokens gradients, pageCanvas & ServioDomainPalette', () {
    test('exposes Phase 9 gradients and pageCanvas helper', () {
      expect(ServioColorTokens.brandGradient.colors, const [
        Color(0xFFF43F5E),
        Color(0xFF0F4C81),
      ]);
      expect(ServioColorTokens.spayGradient.colors, const [
        Color(0xFFF43F5E),
        Color(0xFF6D28D9),
        Color(0xFF0F4C81),
      ]);
      expect(ServioColorTokens.authHeaderGradient.colors, const [
        Color(0xFF0F4C81),
        Color(0xFF1A64A3),
        Color(0xFFF43F5E),
      ]);
      expect(ServioColorTokens.aiStudioGradient.colors, const [
        Color(0xFF0F4C81),
        Color(0xFF6D28D9),
      ]);

      expect(
        ServioColorTokens.light.pageCanvas(false),
        ServioColorTokens.light.surfaceSubtle,
      );
      expect(
        ServioColorTokens.dark.pageCanvas(true),
        ServioColorTokens.dark.background,
      );
    });

    test('resolves all 8 semantic domain palettes with >= 4.5:1 contrast in Light and Dark Mode', () {
      const domains = [
        'repair',
        'home',
        'cleaning',
        'maintenance',
        'environment',
        'automotive',
        'sparepart',
        'all',
      ];

      for (final mode in [
        (name: 'Light', tokens: ServioColorTokens.light),
        (name: 'Dark', tokens: ServioColorTokens.dark),
      ]) {
        final seenTriples = <String>{};
        for (final domain in domains) {
          final resolved = ServioDomainPalette.resolve(mode.tokens, domain);
          final ratio = _contrastRatio(
            resolved.foreground,
            resolved.background,
            mode.tokens.surfaceCard,
          );
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason:
                '${mode.name} $domain contrast ratio $ratio should be >= 4.5:1',
          );
          seenTriples.add(
            '${resolved.background.toARGB32()}-'
            '${resolved.foreground.toARGB32()}-'
            '${resolved.border.toARGB32()}',
          );
        }
        expect(
          seenTriples.length,
          domains.length,
          reason: '${mode.name} should have 8 distinct domain palettes',
        );

        expect(
          ServioDomainPalette.resolve(mode.tokens, 'products'),
          ServioDomainPalette.resolve(mode.tokens, 'sparepart'),
        );
      }
    });
  });

  group('Phase 9 RouteNames & RouteGuards updates', () {
    test('customerSettings route and bottom-bar visibility rules match Phase 9 spec', () {
      expect(RouteNames.customerSettings, '/settings');
      expect(RouteNames.showsBottomBar(RouteNames.customerSettings), isFalse);
      expect(RouteNames.showsBottomBar(RouteNames.customerOrders), isFalse);
      expect(RouteNames.showsBottomBar(RouteNames.notifications), isFalse);

      expect(RouteNames.showsBottomBar(RouteNames.customerHome), isTrue);
      expect(RouteNames.showsBottomBar(RouteNames.customerShell), isTrue);
      expect(RouteNames.showsBottomBar(RouteNames.smartDiscovery), isTrue);
      expect(RouteNames.showsBottomBar(RouteNames.customerAccount), isTrue);

      expect(
        RouteGuards.isCustomerProtectedRoute(RouteNames.customerSettings),
        isTrue,
      );
      expect(
        RouteGuards.resolveRedirect(
          targetRoute: RouteNames.customerSettings,
          role: ServioRole.guest,
        ),
        RouteNames.login,
      );
      expect(
        RouteGuards.resolveRedirect(
          targetRoute: RouteNames.customerSettings,
          role: ServioRole.customer,
        ),
        isNull,
      );
      expect(
        RouteGuards.resolveRedirect(
          targetRoute: RouteNames.customerSettings,
          role: ServioRole.worker,
        ),
        RouteNames.workerDashboard,
      );
    });
  });

  group('Canvas background hierarchy & responsive checks', () {
    for (final isDark in [false, true]) {
      testWidgets(
        'CustomerShellScaffold and FocusedPageScaffold use pageCanvas without overflow at 360px & 1.3x (${isDark ? 'Dark' : 'Light'})',
        (tester) async {
          tester.view.physicalSize = const Size(360, 780);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final expectedCanvas = isDark
              ? ServioColorTokens.dark.background
              : ServioColorTokens.light.surfaceSubtle;

          await tester.pumpWidget(
            MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
              child: MaterialApp(
                theme: AppTheme.light(),
                darkTheme: AppTheme.dark(),
                themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
                home: CustomerShellScaffold(
                  currentIndex: 0,
                  onTabTap: (_) {},
                  body: const Center(child: Text('Shell Body')),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final shellScaffold = tester.widget<Scaffold>(find.byType(Scaffold));
          expect(shellScaffold.backgroundColor, expectedCanvas);
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(
            MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
              child: MaterialApp(
                theme: AppTheme.light(),
                darkTheme: AppTheme.dark(),
                themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
                home: const FocusedPageScaffold(
                  title: 'Pengaturan Akun & Keamanan',
                  subtitle: 'Kelola preferensi tampilan',
                  body: Center(child: Text('Focused Body')),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final focusedScaffold = tester.widget<Scaffold>(find.byType(Scaffold));
          expect(focusedScaffold.backgroundColor, expectedCanvas);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('FlyToCartOverlay', () {
    testWidgets('runs 3-stage flight, increments cartBounceTick, and calls onLanded', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final sourceKey = GlobalKey();
      final cartKey = GlobalKey();
      final initialTick = FlyToCartOverlay.cartBounceTick.value;
      var landedCount = 0;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: Builder(
                builder: (context) => Stack(
                  children: [
                    Positioned(
                      right: 16,
                      top: 24,
                      child: SizedBox(
                        key: cartKey,
                        width: 48,
                        height: 48,
                        child: const Icon(Icons.shopping_cart_outlined),
                      ),
                    ),
                    Positioned(
                      left: 48,
                      bottom: 120,
                      child: ElevatedButton(
                        key: sourceKey,
                        onPressed: () {
                          FlyToCartOverlay.launch(
                            context,
                            sourceKey: sourceKey,
                            targetCartKey: cartKey,
                            label: 'Kapasitor AC',
                            domainId: 'sparepart',
                            onLanded: () => landedCount++,
                          );
                        },
                        child: const Text('Tambah'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(sourceKey));
      await tester.pump();
      expect(find.bySemanticsLabel('Kapasitor AC'), findsOneWidget);
      expect(landedCount, 0);

      // Mid-Stage 1 and Stage 2
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.bySemanticsLabel('Kapasitor AC'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.bySemanticsLabel('Kapasitor AC'), findsOneWidget);

      // Finish Stage 3 landing (> 760ms total)
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();

      expect(find.bySemanticsLabel('Kapasitor AC'), findsNothing);
      expect(FlyToCartOverlay.cartBounceTick.value, initialTick + 1);
      expect(landedCount, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('skips animation immediately when reduceMotion is enabled', (
      tester,
    ) async {
      final sourceKey = GlobalKey();
      final cartKey = GlobalKey();
      final initialTick = FlyToCartOverlay.cartBounceTick.value;
      var landedCount = 0;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: Scaffold(
              body: Builder(
                builder: (context) => Column(
                  children: [
                    SizedBox(key: cartKey, width: 48, height: 48),
                    ElevatedButton(
                      key: sourceKey,
                      onPressed: () {
                        FlyToCartOverlay.launch(
                          context,
                          sourceKey: sourceKey,
                          targetCartKey: cartKey,
                          label: 'Filter Oli',
                          domainId: 'automotive',
                          onLanded: () => landedCount++,
                        );
                      },
                      child: const Text('Tambah'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(sourceKey));
      await tester.pump();

      expect(find.bySemanticsLabel('Filter Oli'), findsNothing);
      expect(FlyToCartOverlay.cartBounceTick.value, initialTick + 1);
      expect(landedCount, 1);
    });

    testWidgets('skips safely when targetCartKey is unmounted or Overlay is absent', (
      tester,
    ) async {
      final unmountedKey = GlobalKey();
      final initialTick = FlyToCartOverlay.cartBounceTick.value;
      var landedCount = 0;

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Builder(
            builder: (context) => GestureDetector(
              onTap: () {
                FlyToCartOverlay.launch(
                  context,
                  targetCartKey: unmountedKey,
                  label: 'No Overlay',
                  onLanded: () => landedCount++,
                );
              },
              child: const Text('Trigger'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Trigger'));
      await tester.pump();

      expect(FlyToCartOverlay.cartBounceTick.value, initialTick + 1);
      expect(landedCount, 1);
    });

    testWidgets('disposes cleanly without throwing if widget tree tears down mid-flight', (
      tester,
    ) async {
      final sourceKey = GlobalKey();
      final cartKey = GlobalKey();
      var landedCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: Builder(
              builder: (context) => Stack(
                children: [
                  Positioned(
                    right: 16,
                    top: 16,
                    child: SizedBox(key: cartKey, width: 48, height: 48),
                  ),
                  Positioned(
                    left: 32,
                    bottom: 80,
                    child: ElevatedButton(
                      key: sourceKey,
                      onPressed: () {
                        FlyToCartOverlay.launch(
                          context,
                          sourceKey: sourceKey,
                          targetCartKey: cartKey,
                          label: 'Mid-flight Item',
                          domainId: 'repair',
                          onLanded: () => landedCount++,
                        );
                      },
                      child: const Text('Launch'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(sourceKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));
      expect(find.bySemanticsLabel('Mid-flight Item'), findsOneWidget);

      // Unmount entire MaterialApp + Overlay mid-flight
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 600));

      expect(landedCount, 0);
      expect(tester.takeException(), isNull);
    });
  });
}
