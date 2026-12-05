import 'package:flutter/material.dart';

import 'app.dart';
import 'core/state/app_session_controller.dart';
import 'core/theme/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final themeController = ThemeController();
  await themeController.load();
  final sessionController = AppSessionController();

  runApp(
    ServioApp(
      themeController: themeController,
      sessionController: sessionController,
    ),
  );
}
