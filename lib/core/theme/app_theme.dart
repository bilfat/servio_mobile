import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_radius.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// Builds Servio Light and Dark [ThemeData] and exposes [ServioThemeContext].
class AppTheme {
  const AppTheme._();

  /// Official Light Mode [ThemeData].
  static ThemeData light() => _build(Brightness.light, ServioColorTokens.light);

  /// Official Deep Navy-Slate Dark Mode [ThemeData].
  static ThemeData dark() => _build(Brightness.dark, ServioColorTokens.dark);

  static ThemeData _build(Brightness brightness, ServioColorTokens colors) {
    final isDark = brightness == Brightness.dark;
    final textTheme = AppTypography.buildTextTheme(colors);
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: isDark ? colors.primaryBright : colors.primary,
      onPrimary: ServioColorTokens.onPrimary,
      secondary: colors.secondary,
      onSecondary: ServioColorTokens.onPrimary,
      error: colors.error,
      onError: ServioColorTokens.onPrimary,
      surface: colors.surfaceCard,
      onSurface: colors.textPrimary,
      surfaceContainerHighest: colors.surfaceElevated,
      surfaceContainerLow: colors.surfaceSubtle,
      outline: colors.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colors.background,
      textTheme: textTheme,
      extensions: [colors],
      dividerTheme: DividerThemeData(
        color: colors.border,
        thickness: 1.0,
        space: 1.0,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.h2,
      ),
      cardTheme: CardThemeData(
        color: colors.surfaceCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.cardAll,
          side: BorderSide(color: colors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfaceSoft,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        hintStyle: textTheme.bodyPrimary.copyWith(color: colors.textMuted),
        border: OutlineInputBorder(
          borderRadius: AppRadius.inputAll,
          borderSide: BorderSide(color: colors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.inputAll,
          borderSide: BorderSide(color: colors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.inputAll,
          borderSide: BorderSide(
            color: isDark ? colors.primaryBright : colors.primary,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.inputAll,
          borderSide: BorderSide(color: colors.error),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: ServioColorTokens.onPrimary,
          disabledBackgroundColor: colors.surfaceSoft,
          disabledForegroundColor: colors.textDisabled,
          elevation: 0,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          ),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.inputAll),
          textStyle: textTheme.bodyPrimary.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: isDark ? colors.primaryBright : colors.primary,
          side: BorderSide(color: colors.border),
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          ),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.inputAll),
          textStyle: textTheme.bodyPrimary.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: isDark ? colors.primaryBright : colors.primary,
          minimumSize: const Size(48, 48),
          textStyle: textTheme.bodyPrimary.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surfaceElevated,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheetTop),
        showDragHandle: true,
        dragHandleColor: colors.border,
        dragHandleSize: const Size(36, 4),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.heroAll),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: colors.surfaceElevated,
        contentTextStyle: textTheme.bodyPrimary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
      ),
    );
  }
}

/// Convenient BuildContext accessors for Servio theme tokens.
extension ServioThemeContext on BuildContext {
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;

  ServioColorTokens get servioColors =>
      Theme.of(this).extension<ServioColorTokens>() ??
      (isDarkMode ? ServioColorTokens.dark : ServioColorTokens.light);

  TextTheme get servioText => Theme.of(this).textTheme;
}
