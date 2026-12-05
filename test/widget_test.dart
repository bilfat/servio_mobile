import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/app.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/theme_controller.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'ServioApp launches SplashScreen, transitions to Onboarding, and supports ThemeController switching',
    (tester) async {
      final themeController = ThemeController();
      final sessionController = AppSessionController();

      await tester.pumpWidget(
        ServioApp(
          themeController: themeController,
          sessionController: sessionController,
        ),
      );

      expect(find.text('Servio'), findsOneWidget);
      expect(find.text('More Than Service, A Better Everyday.'), findsOneWidget);

      await themeController.setThemeMode(ThemeMode.dark);
      await tester.pump();
      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.themeMode, ThemeMode.dark);

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(
        find.text('Urusan Rumah & Kendaraan Beres Tanpa Ribet'),
        findsOneWidget,
      );
    },
  );
}
