import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/onboarding/screens/onboarding_screen.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'Onboarding renders slides, CTAs, marks seen on skip, and avoids overflow at 1.3x scale',
    (tester) async {
      final session = AppSessionController();
      String? navigatedRoute;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          onGenerateRoute: (settings) {
            navigatedRoute = settings.name;
            return MaterialPageRoute(
              builder: (_) => const Scaffold(body: Text('Target')),
            );
          },
          home: OnboardingScreen(session: session),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Urusan Rumah & Kendaraan Beres Tanpa Ribet'),
        findsOneWidget,
      );
      expect(find.text('Masuk'), findsOneWidget);
      expect(find.text('Daftar Pelanggan'), findsOneWidget);

      await tester.tap(find.text('Lewati'));
      await tester.pumpAndSettle();
      expect(session.hasSeenOnboarding, isTrue);
      expect(session.isGuest, isTrue);
      expect(navigatedRoute, RouteNames.customerShell);
    },
  );

  testWidgets(
    'Onboarding swipes through all 5 slides and shows S-Pay emblem on Slide 4',
    (tester) async {
      final session = AppSessionController();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: OnboardingScreen(session: session),
        ),
      );
      await tester.pumpAndSettle();

      const expectedHeadlines = [
        'Urusan Rumah & Kendaraan Beres Tanpa Ribet',
        'Cek Dugaan Kerusakan & Estimasi Sebelum Order',
        'Pantau Teknisi Live, Biaya Wajib Izinmu',
        'Uangmu Ditahan Aman Sampai Kerja Tuntas',
        'Ada Garansi Resmi & Tim Pembela Jika Bermasalah',
      ];

      expect(find.text(expectedHeadlines[0]), findsOneWidget);

      for (int i = 1; i < expectedHeadlines.length; i++) {
        await tester.fling(
          find.byType(PageView),
          const Offset(-400, 0),
          1200,
        );
        await tester.pumpAndSettle();
        expect(find.text(expectedHeadlines[i]), findsOneWidget);

        if (i == 3) {
          final spayImages = tester
              .widgetList<Image>(find.byType(Image))
              .where(
                (img) =>
                    img.image is AssetImage &&
                    (img.image as AssetImage).assetName ==
                        'assets/images/logo_spay.png',
              );
          expect(spayImages, isNotEmpty);
        }
      }
    },
  );

  testWidgets(
    'Onboarding bottom CTAs navigate to login, register, guest shell, and worker invitation',
    (tester) async {
      Future<String?> tapCtaAndCaptureRoute(String label) async {
        final session = AppSessionController();
        String? navigatedRoute;

        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            theme: AppTheme.light(),
            onGenerateRoute: (settings) {
              navigatedRoute = settings.name;
              return MaterialPageRoute(
                builder: (_) => Scaffold(body: Text('Target: ${settings.name}')),
              );
            },
            home: OnboardingScreen(session: session),
          ),
        );
        await tester.pumpAndSettle();

        final target = find.text(label);
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
        expect(session.hasSeenOnboarding, isTrue);
        return navigatedRoute;
      }

      expect(await tapCtaAndCaptureRoute('Masuk'), RouteNames.login);
      expect(
        await tapCtaAndCaptureRoute('Daftar Pelanggan'),
        RouteNames.register,
      );
      expect(
        await tapCtaAndCaptureRoute('Jelajahi Sebagai Tamu'),
        RouteNames.customerShell,
      );
      expect(
        await tapCtaAndCaptureRoute('Aktivasi Undangan Teknisi'),
        RouteNames.workerInvitation,
      );
    },
  );

  testWidgets(
    'Onboarding renders cleanly on 360px narrow width in Dark Mode at 1.3x scale',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final session = AppSessionController();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: OnboardingScreen(session: session),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Urusan Rumah & Kendaraan Beres Tanpa Ribet'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'OnboardingBottomActions slide dots and Lanjut button meet >= 48x48dp touch targets on 360px at 1.3x scale',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final session = AppSessionController();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: OnboardingScreen(session: session),
        ),
      );
      await tester.pumpAndSettle();

      final lanjutInkWell = find.ancestor(
        of: find.text('Lanjut'),
        matching: find.byType(InkWell),
      );
      expect(lanjutInkWell, findsOneWidget);
      final lanjutSize = tester.getSize(lanjutInkWell);
      expect(lanjutSize.width, greaterThanOrEqualTo(48));
      expect(lanjutSize.height, greaterThanOrEqualTo(48));

      for (int i = 1; i <= 5; i++) {
        final dotInkWell = find.descendant(
          of: find.bySemanticsLabel('Slide $i'),
          matching: find.byType(InkWell),
        );
        expect(dotInkWell, findsOneWidget);
        final dotSize = tester.getSize(dotInkWell);
        expect(dotSize.width, greaterThanOrEqualTo(48));
        expect(dotSize.height, greaterThanOrEqualTo(48));
      }

      expect(tester.takeException(), isNull);
    },
  );
}
