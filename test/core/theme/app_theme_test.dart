import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:servio_mobile/core/theme/app_colors.dart';
import 'package:servio_mobile/core/theme/app_glass.dart';
import 'package:servio_mobile/core/theme/app_motion.dart';
import 'package:servio_mobile/core/theme/app_radius.dart';
import 'package:servio_mobile/core/theme/app_shadows.dart';
import 'package:servio_mobile/core/theme/app_spacing.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/core/theme/app_typography.dart';
import 'package:servio_mobile/core/theme/theme_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  group('ServioColorTokens & AppTheme', () {
    test('AppTheme exposes exact Light and Dark ServioColorTokens', () {
      final light = AppTheme.light().extension<ServioColorTokens>()!;
      final dark = AppTheme.dark().extension<ServioColorTokens>()!;

      // Light mode tokens from design.md section 3.1
      expect(light.primary, const Color(0xFF0F4C81));
      expect(light.primaryDark, const Color(0xFF0B3860));
      expect(light.primaryLight, const Color(0xFF1A64A3));
      expect(light.secondary, const Color(0xFFF43F5E));
      expect(light.secondaryDark, const Color(0xFFE11D48));
      expect(light.secondaryLight, const Color(0xFFFB7185));
      expect(light.sky, const Color(0xFFE0F2FE));
      expect(light.skyLight, const Color(0xFFF0F9FF));
      expect(light.ivory, const Color(0xFFFFF8F1));
      expect(light.ivoryLight, const Color(0xFFFFFCF9));
      expect(light.background, const Color(0xFFFFFFFF));
      expect(light.surfaceSubtle, const Color(0xFFF8FAFC));
      expect(light.surfaceSoft, const Color(0xFFF1F5F9));
      expect(light.border, const Color(0xFFE2E8F0));
      expect(light.textPrimary, const Color(0xFF172033));
      expect(light.textSecondary, const Color(0xFF64748B));
      expect(light.textMuted, const Color(0xFF94A3B8));
      expect(light.textDisabled, const Color(0xFFCBD5E1));
      expect(light.success, const Color(0xFF10B981));
      expect(light.successSubtle, const Color(0xFFECFDF5));
      expect(light.warning, const Color(0xFFF59E0B));
      expect(light.warningSubtle, const Color(0xFFFFFBEB));
      expect(light.error, const Color(0xFFEF4444));
      expect(light.errorSubtle, const Color(0xFFFEF2F2));
      expect(light.info, const Color(0xFF8B5CF6));
      expect(light.infoSubtle, const Color(0xFFF5F3FF));

      // Dark mode Deep Navy-Slate tokens from design.md section 3.2
      expect(dark.background, const Color(0xFF090E1A));
      expect(dark.surfaceCard, const Color(0xFF111A2C));
      expect(dark.surfaceElevated, const Color(0xFF1A263E));
      expect(dark.surfaceSoft, const Color(0xFF162035));
      expect(dark.border, const Color(0xFF24324D));
      expect(dark.primaryBright, const Color(0xFF3898EC));
      expect(dark.secondary, const Color(0xFFFB7185));
      expect(dark.textPrimary, const Color(0xFFF8FAFC));
      expect(dark.textSecondary, const Color(0xFF94A3B8));
      expect(dark.textMuted, const Color(0xFF64748B));
      expect(dark.success, const Color(0xFF34D399));
      expect(dark.warning, const Color(0xFFFBBF24));
      expect(dark.error, const Color(0xFFF87171));
      expect(dark.info, const Color(0xFFA78BFA));
    });

    test('ServioColorTokens supports copyWith and lerp', () {
      final light = ServioColorTokens.light;
      final dark = ServioColorTokens.dark;

      final copied = light.copyWith(primary: dark.primaryBright);
      expect(copied.primary, dark.primaryBright);
      expect(copied.background, light.background);

      final lerpedStart = light.lerp(dark, 0.0);
      expect(lerpedStart.background, light.background);
      final lerpedEnd = light.lerp(dark, 1.0);
      expect(lerpedEnd.background, dark.background);
    });
  });

  group('AppRadius & AppSpacing', () {
    test('AppRadius tokens match design.md and concentric clamps cleanly', () {
      expect(AppRadius.xs, 8.0);
      expect(AppRadius.input, 14.0);
      expect(AppRadius.card, 16.0);
      expect(AppRadius.hero, 24.0);
      expect(AppRadius.onboardingStage, 28.0);
      expect(AppRadius.pill, 999.0);

      expect(AppRadius.concentric(24, 8), 16);
      expect(AppRadius.concentric(16, 8), 8);
      expect(AppRadius.concentric(8, 12), 0);
    });

    test('AppSpacing tokens match design.md', () {
      expect(AppSpacing.xs, 4.0);
      expect(AppSpacing.sm, 8.0);
      expect(AppSpacing.md, 12.0);
      expect(AppSpacing.lg, 16.0);
      expect(AppSpacing.xl, 20.0);
      expect(AppSpacing.xxl, 24.0);
    });

    testWidgets('AppSpacing.bottomNavClearance adds bottom safe area padding', (
      tester,
    ) async {
      late double clearance;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(padding: EdgeInsets.only(bottom: 34)),
          child: Builder(
            builder: (context) {
              clearance = AppSpacing.bottomNavClearance(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(clearance, 96.0 + 34.0);
    });
  });

  group('AppTypography', () {
    test('AppTypography exposes exact scale and tabularStyle', () {
      expect(AppTypography.displayHero.fontSize, inInclusiveRange(28.0, 30.0));
      expect(AppTypography.h1.fontSize, inInclusiveRange(22.0, 24.0));
      expect(AppTypography.h2.fontSize, 18.0);
      expect(AppTypography.h3.fontSize, inInclusiveRange(15.0, 16.0));
      expect(AppTypography.bodyPrimary.fontSize, 14.0);
      expect(AppTypography.bodySecondary.fontSize, 13.0);
      expect(AppTypography.caption.fontSize, 12.0);
      expect(AppTypography.microLabel.fontSize, inInclusiveRange(10.5, 11.0));

      final tabular = AppTypography.tabularStyle(AppTypography.displayHero);
      expect(tabular.fontFeatures, contains(const FontFeature.tabularFigures()));
    });
  });

  group('AppShadows, AppGlass & AppMotion', () {
    test('AppShadows uses blue-tinted shadows in light mode and none in dark', () {
      final lightCard = AppShadows.card(false);
      final darkCard = AppShadows.card(true);
      final lightBar = AppShadows.floatingBar(false);

      expect(lightCard, isNotEmpty);
      expect(lightCard.first.color.toARGB32() & 0x00FFFFFF, 0x000F4C81);
      expect(darkCard, isEmpty);
      expect(lightBar, isNotEmpty);
      expect(lightBar.first.blurRadius, 28.0);
    });

    test('AppGlass exposes tier decorations and blur parameters', () {
      expect(AppGlass.blurSigma, 16.0);
      expect(AppGlass.maxActiveBlurLayersPerScreen, 2);

      final solid = AppGlass.solidSurface(ServioColorTokens.light);
      expect(solid.color, ServioColorTokens.light.surfaceCard);

      final frosted = AppGlass.frostedOverlay(ServioColorTokens.dark);
      expect(frosted.color, ServioColorTokens.dark.glassFill);

      final lightCapsule = AppGlass.floatingCapsule(
        ServioColorTokens.light,
        isDark: false,
      );
      expect(lightCapsule.boxShadow, isNotEmpty);
      expect(
        AppGlass.activePillHighlight(false),
        ServioColorTokens.lightActivePill,
      );
      expect(
        AppGlass.activePillHighlight(true),
        ServioColorTokens.darkActivePill,
      );
    });

    test('AppMotion exposes durations and curves matching design.md', () {
      expect(
        AppMotion.instant.inMilliseconds,
        inInclusiveRange(80, 120),
      );
      expect(AppMotion.fast.inMilliseconds, 180);
      expect(AppMotion.defaultDuration.inMilliseconds, 220);
      expect(
        AppMotion.comfort.inMilliseconds,
        inInclusiveRange(280, 360),
      );
      expect(
        AppMotion.hero.inMilliseconds,
        inInclusiveRange(450, 600),
      );
      expect(AppMotion.easeDefault, const Cubic(0.16, 1.0, 0.3, 1.0));
      expect(AppMotion.easeHero, Curves.easeOutBack);
    });

    testWidgets('AppMotion.resolveDuration respects disableAnimations', (
      tester,
    ) async {
      late Duration reduced;
      late Duration normal;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Builder(
            builder: (context) {
              reduced = AppMotion.resolveDuration(context, AppMotion.fast);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: false),
          child: Builder(
            builder: (context) {
              normal = AppMotion.resolveDuration(context, AppMotion.fast);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(reduced, Duration.zero);
      expect(normal, AppMotion.fast);
    });
  });

  group('ThemeController', () {
    test('ThemeController persists ThemeMode across instances', () async {
      final c1 = ThemeController();
      await c1.load();
      expect(c1.themeMode, ThemeMode.system);

      await c1.setThemeMode(ThemeMode.dark);
      expect(c1.themeMode, ThemeMode.dark);

      final c2 = ThemeController();
      await c2.load();
      expect(c2.themeMode, ThemeMode.dark);

      await c2.toggleLightDark();
      expect(c2.themeMode, ThemeMode.light);

      await c2.setThemeMode(ThemeMode.system);
      await c2.toggleLightDark(platformBrightness: Brightness.dark);
      expect(c2.themeMode, ThemeMode.light);
    });
  });

  group('BuildContext Theme Extensions & Widget Rendering', () {
    testWidgets(
      'ServioThemeContext provides Light and Dark tokens cleanly when allowRuntimeFetching is false',
      (tester) async {
        late ServioColorTokens capturedColors;
        late TextTheme capturedText;
        late bool capturedDark;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: ThemeMode.light,
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  capturedColors = context.servioColors;
                  capturedText = context.servioText;
                  capturedDark = context.isDarkMode;
                  return Text('Servio Light', style: capturedText.bodyPrimary);
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(capturedDark, isFalse);
        expect(capturedColors.background, const Color(0xFFFFFFFF));
        expect(capturedText.bodyPrimary.fontSize, 14.0);
        expect(find.text('Servio Light'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: ThemeMode.dark,
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  capturedColors = context.servioColors;
                  capturedText = context.servioText;
                  capturedDark = context.isDarkMode;
                  return Text('Servio Dark', style: capturedText.h1);
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(capturedDark, isTrue);
        expect(capturedColors.background, const Color(0xFF090E1A));
        expect(capturedText.h1.fontSize, inInclusiveRange(22.0, 24.0));
        expect(find.text('Servio Dark'), findsOneWidget);
      },
    );
  });
}
