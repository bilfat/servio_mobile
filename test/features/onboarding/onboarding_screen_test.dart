import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/onboarding/models/onboarding_slide_model.dart';
import 'package:servio_mobile/features/onboarding/screens/onboarding_screen.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  Widget wrap({required Widget child, TextScaler? scaler, ThemeData? theme}) {
    return MaterialApp(
      theme: theme ?? AppTheme.light(),
      builder: (context, inner) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: scaler ?? TextScaler.noScaling,
        ),
        child: inner!,
      ),
      onGenerateRoute: (settings) => MaterialPageRoute(
        builder: (_) => Scaffold(body: Text('Target: ${settings.name}')),
      ),
      home: child,
    );
  }

  testWidgets('Onboarding shows the first headline, Lanjut, and Lewati', (
    tester,
  ) async {
    final session = AppSessionController();
    addTearDown(session.dispose);

    await tester.pumpWidget(wrap(child: OnboardingScreen(session: session)));
    await tester.pumpAndSettle();

    expect(
      find.text(OnboardingSlideModel.slides.first.headline),
      findsOneWidget,
    );
    expect(find.text('Lanjut'), findsOneWidget);
    expect(find.text('Lewati'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Lewati marks onboarding seen and enters guest shell', (
    tester,
  ) async {
    final session = AppSessionController();
    addTearDown(session.dispose);

    await tester.pumpWidget(wrap(child: OnboardingScreen(session: session)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lewati'));
    await tester.pumpAndSettle();

    expect(session.hasSeenOnboarding, isTrue);
    expect(session.isGuest, isTrue);
    expect(find.text('Target: ${RouteNames.customerShell}'), findsOneWidget);
  });

  testWidgets('Lanjut advances through all slides and the last step says Mulai', (
    tester,
  ) async {
    final session = AppSessionController();
    addTearDown(session.dispose);

    await tester.pumpWidget(wrap(child: OnboardingScreen(session: session)));
    await tester.pumpAndSettle();

    for (var i = 1; i < OnboardingSlideModel.slides.length; i++) {
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
      expect(
        find.text(OnboardingSlideModel.slides[i].headline),
        findsOneWidget,
      );
    }

    expect(find.text('Mulai'), findsOneWidget);
    expect(find.text('Lanjut'), findsNothing);
  });

  testWidgets('Mulai opens the start sheet with all entry paths', (
    tester,
  ) async {
    final session = AppSessionController();
    addTearDown(session.dispose);

    await tester.pumpWidget(wrap(child: OnboardingScreen(session: session)));
    await tester.pumpAndSettle();

    for (var i = 1; i < OnboardingSlideModel.slides.length; i++) {
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Mulai'));
    await tester.pumpAndSettle();

    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Daftar Pelanggan'), findsOneWidget);
    expect(find.text('Jelajahi Sebagai Tamu'), findsOneWidget);
    expect(find.text('Aktivasi Undangan Teknisi'), findsOneWidget);
  });

  testWidgets('Start sheet Masuk navigates to login after marking seen', (
    tester,
  ) async {
    final session = AppSessionController();
    addTearDown(session.dispose);

    await tester.pumpWidget(wrap(child: OnboardingScreen(session: session)));
    await tester.pumpAndSettle();

    for (var i = 1; i < OnboardingSlideModel.slides.length; i++) {
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Mulai'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(session.hasSeenOnboarding, isTrue);
    expect(find.text('Target: ${RouteNames.login}'), findsOneWidget);
  });

  testWidgets('Start sheet guest path enters the customer shell', (
    tester,
  ) async {
    final session = AppSessionController();
    addTearDown(session.dispose);

    await tester.pumpWidget(wrap(child: OnboardingScreen(session: session)));
    await tester.pumpAndSettle();

    for (var i = 1; i < OnboardingSlideModel.slides.length; i++) {
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Mulai'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jelajahi Sebagai Tamu'));
    await tester.pumpAndSettle();

    expect(session.isGuest, isTrue);
    expect(find.text('Target: ${RouteNames.customerShell}'), findsOneWidget);
  });

  testWidgets('Onboarding renders on 360px width in dark mode at 1.3x scale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final session = AppSessionController();
    addTearDown(session.dispose);

    await tester.pumpWidget(
      wrap(
        theme: AppTheme.dark(),
        scaler: const TextScaler.linear(1.3),
        child: OnboardingScreen(session: session),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(OnboardingSlideModel.slides.first.headline),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Progress dots and Lanjut meet 48dp minimum touch targets', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final session = AppSessionController();
    addTearDown(session.dispose);

    await tester.pumpWidget(wrap(child: OnboardingScreen(session: session)));
    await tester.pumpAndSettle();

    final lanjut = find.ancestor(
      of: find.text('Lanjut'),
      matching: find.byType(InkWell),
    );
    expect(lanjut, findsOneWidget);
    expect(tester.getSize(lanjut).height, greaterThanOrEqualTo(48));

    for (var i = 1; i <= OnboardingSlideModel.slides.length; i++) {
      final dot = find.ancestor(
        of: find.bySemanticsLabel('Slide $i dari 5'),
        matching: find.byType(InkWell),
      );
      if (dot.evaluate().isEmpty) continue;
      expect(tester.getSize(dot.first).height, greaterThanOrEqualTo(48));
    }
    expect(tester.takeException(), isNull);
  });
}
