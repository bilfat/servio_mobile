import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/app_colors.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/data/mock/mock_auth_users.dart';
import 'package:servio_mobile/features/auth/screens/login_screen.dart';
import 'package:servio_mobile/features/auth/screens/register_customer_screen.dart';
import 'package:servio_mobile/features/auth/widgets/auth_curved_gradient_header.dart';
import 'package:servio_mobile/features/onboarding/models/onboarding_slide_model.dart';
import 'package:servio_mobile/features/onboarding/screens/onboarding_screen.dart';
import 'package:servio_mobile/features/onboarding/widgets/onboarding_3d_stage.dart';
import 'package:servio_mobile/features/onboarding/widgets/onboarding_isometric_painters.dart';
import 'package:servio_mobile/shared/widgets/status_badge.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'OnboardingScreen renders all 5 bundled Gojek-style illustration assets and interactive stage pulse',
    (tester) async {
      final session = AppSessionController();
      addTearDown(session.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: OnboardingScreen(session: session),
        ),
      );
      await tester.pumpAndSettle();

      for (int i = 0; i < OnboardingSlideModel.slides.length; i++) {
        final slide = OnboardingSlideModel.slides[i];
        expect(find.text(slide.headline), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Semantics &&
                w.properties.label == 'Ilustrasi interaktif ${slide.stageTag}',
          ),
          findsOneWidget,
        );

        final expectedAsset = 'assets/images/onboarding_${i + 1}.jpg';
        final matchingImages = tester
            .widgetList<Image>(find.byType(Image))
            .where(
              (img) =>
                  img.image is AssetImage &&
                  (img.image as AssetImage).assetName == expectedAsset,
            );
        expect(
          matchingImages,
          isNotEmpty,
          reason: 'Expected bundled image $expectedAsset on slide ${i + 1}',
        );

        // Tap interactive stage to trigger pulse feedback without error.
        await tester.tap(find.byKey(ValueKey('onboarding_image_${i + 1}')));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();

        if (i < OnboardingSlideModel.slides.length - 1) {
          await tester.tap(find.text('Lanjut'));
          await tester.pumpAndSettle();
        }
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Onboarding3dStage falls back to OnboardingIsometricScenePainter when image fails',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: Onboarding3dStage(
              slideIndex: 99,
              pageOffset: 99.0,
              stageTag: 'Fallback Stage',
              badgeTone: StatusBadgeTone.primary,
              height: 200,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final imageWidget = tester.widget<Image>(
        find.byKey(const ValueKey('onboarding_image_100')),
      );
      expect(imageWidget.errorBuilder, isNotNull);

      final fallbackWidget = imageWidget.errorBuilder!(
        tester.element(find.byKey(const ValueKey('onboarding_image_100'))),
        Exception('Missing asset'),
        StackTrace.empty,
      );
      expect(fallbackWidget, isA<CustomPaint>());
      expect(
        (fallbackWidget as CustomPaint).painter,
        isA<OnboardingIsometricScenePainter>(),
      );
    },
  );

  testWidgets(
    'LoginScreen renders AuthCurvedGradientHeader, validates, and supports returnUrl login flow',
    (tester) async {
      final session = AppSessionController();
      addTearDown(session.dispose);
      String? navigatedRoute;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          onGenerateRoute: (settings) {
            navigatedRoute = settings.name;
            return MaterialPageRoute(
              builder: (_) => Scaffold(body: Text('Dest: ${settings.name}')),
            );
          },
          home: LoginScreen(
            session: session,
            returnUrl: RouteNames.spay,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AuthCurvedGradientHeader), findsOneWidget);
      expect(find.text('Selamat Datang'), findsOneWidget);
      expect(find.byType(ClipPath), findsOneWidget);

      final headerDecoratedBox = tester
          .widgetList<Container>(
            find.descendant(
              of: find.byType(AuthCurvedGradientHeader),
              matching: find.byType(Container),
            ),
          )
          .firstWhere(
            (c) =>
                c.decoration is BoxDecoration &&
                (c.decoration as BoxDecoration).gradient ==
                    ServioColorTokens.authHeaderGradient,
          );
      expect(headerDecoratedBox, isNotNull);

      // Validation error on empty submit
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();
      expect(find.textContaining('wajib diisi'), findsWidgets);

      // Valid customer login honors returnUrl
      await tester.enterText(
        find.byType(TextFormField).at(0),
        MockAuthUsers.demoCustomerEmail,
      );
      await tester.enterText(find.byType(TextFormField).at(1), '12345678');
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();

      expect(session.isCustomer, isTrue);
      expect(navigatedRoute, RouteNames.spay);
    },
  );

  testWidgets(
    'RegisterCustomerScreen renders AuthCurvedGradientHeader and back button returns from Step 2 to Step 1',
    (tester) async {
      final session = AppSessionController();
      addTearDown(session.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: RegisterCustomerScreen(session: session),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AuthCurvedGradientHeader), findsOneWidget);
      expect(find.text('Daftar Akun Servio'), findsOneWidget);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Budi Santoso');
      await tester.enterText(fields.at(1), 'budi.santoso@example.com');
      await tester.enterText(fields.at(2), '081298765432');
      await tester.enterText(fields.at(3), 'Secret123!');
      await tester.enterText(fields.at(4), 'Secret123!');

      final checkbox = find.byType(Checkbox);
      await tester.ensureVisible(checkbox);
      await tester.tap(checkbox);
      await tester.pumpAndSettle();

      final submitBtn = find.text('Daftar & Kirim OTP');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(find.textContaining('Verifikasi Kode OTP'), findsOneWidget);
      final headerBackBtn = find.byKey(const ValueKey('auth_header_back_btn'));
      expect(headerBackBtn, findsOneWidget);

      await tester.ensureVisible(headerBackBtn);
      await tester.tap(headerBackBtn);
      await tester.pumpAndSettle();

      expect(find.text('Buat Akun Pelanggan'), findsOneWidget);
    },
  );

  for (final isDark in [false, true]) {
    final modeLabel = isDark ? 'Dark' : 'Light';
    testWidgets(
      'OnboardingScreen, LoginScreen, and RegisterCustomerScreen render with zero overflow on 360px at 1.3x ($modeLabel Mode)',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final session = AppSessionController();
        addTearDown(session.dispose);

        Widget wrap(Widget child) => MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          builder: (context, w) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: w!,
          ),
          home: child,
        );

        await tester.pumpWidget(wrap(OnboardingScreen(session: session)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(wrap(LoginScreen(session: session)));
        await tester.pumpAndSettle();
        expect(find.text('Selamat Datang'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(wrap(RegisterCustomerScreen(session: session)));
        await tester.pumpAndSettle();
        expect(find.text('Daftar Akun Servio'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
