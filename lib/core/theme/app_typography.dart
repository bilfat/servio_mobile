import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Typography tokens for Servio (`Sora` display/headings + `Plus Jakarta Sans` body/labels).
///
/// Mirrors `docs/design.md` Section 4. Falls back to named font families when
/// `GoogleFonts.config.allowRuntimeFetching` is `false` (e.g. offline widget tests
/// without bundled `.ttf` font assets).
class AppTypography {
  const AppTypography._();

  static const String displayFontFamily = 'Sora';
  static const String bodyFontFamily = 'Plus Jakarta Sans';

  /// S-Pay balance & dashboard hero metrics (Sora Bold, 28sp).
  static TextStyle get displayHero => _sora(
    fontSize: 28.0,
    fontWeight: FontWeight.w700,
    height: 1.20,
    letterSpacing: -0.5,
  );

  /// Onboarding headlines & primary screen titles (Sora Bold, 24sp).
  static TextStyle get h1 => _sora(
    fontSize: 24.0,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.3,
  );

  /// Section titles, bottom sheet & modal titles (Sora SemiBold, 18sp).
  static TextStyle get h2 => _sora(
    fontSize: 18.0,
    fontWeight: FontWeight.w600,
    height: 1.30,
    letterSpacing: -0.2,
  );

  /// Service, product, order, and task card titles (Sora SemiBold, 16sp).
  static TextStyle get h3 => _sora(
    fontSize: 16.0,
    fontWeight: FontWeight.w600,
    height: 1.35,
    letterSpacing: 0.0,
  );

  /// Paragraphs, complaint descriptions, chat bubbles, input values (Plus Jakarta Sans, 14sp).
  static TextStyle get bodyPrimary => _plusJakartaSans(
    fontSize: 14.0,
    fontWeight: FontWeight.w400,
    height: 1.50,
    letterSpacing: 0.0,
  );

  /// Card subtitles, address summaries, technician info (Plus Jakarta Sans, 13sp).
  static TextStyle get bodySecondary => _plusJakartaSans(
    fontSize: 13.0,
    fontWeight: FontWeight.w400,
    height: 1.45,
    letterSpacing: 0.0,
  );

  /// Dates, schedule times, form helper captions (Plus Jakarta Sans Medium, 12sp).
  static TextStyle get caption => _plusJakartaSans(
    fontSize: 12.0,
    fontWeight: FontWeight.w500,
    height: 1.40,
    letterSpacing: 0.1,
  );

  /// Bottom bar tab labels and status pills (Plus Jakarta Sans SemiBold, 11sp).
  static TextStyle get microLabel => _plusJakartaSans(
    fontSize: 11.0,
    fontWeight: FontWeight.w600,
    height: 1.20,
    letterSpacing: 0.2,
  );

  /// Applies `FontFeature.tabularFigures()` for Rupiah amounts, balances, and countdowns.
  static TextStyle tabularStyle(TextStyle base) {
    return base.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
  }

  /// Builds a Material [TextTheme] bound to [colors] using Servio font families.
  static TextTheme buildTextTheme(ServioColorTokens colors) {
    final base = GoogleFonts.config.allowRuntimeFetching
        ? GoogleFonts.plusJakartaSansTextTheme()
        : Typography.material2021().englishLike.apply(
            fontFamily: bodyFontFamily,
          );
    final primaryText = colors.textPrimary;
    final secondaryText = colors.textSecondary;

    return base.copyWith(
      displayLarge: displayHero.copyWith(color: primaryText),
      headlineLarge: h1.copyWith(color: primaryText),
      headlineMedium: h2.copyWith(color: primaryText),
      titleLarge: h2.copyWith(color: primaryText),
      titleMedium: h3.copyWith(color: primaryText),
      bodyLarge: bodyPrimary.copyWith(color: primaryText),
      bodyMedium: bodySecondary.copyWith(color: secondaryText),
      bodySmall: caption.copyWith(color: secondaryText),
      labelLarge: bodyPrimary.copyWith(
        fontWeight: FontWeight.w600,
        color: primaryText,
      ),
      labelMedium: caption.copyWith(color: secondaryText),
      labelSmall: microLabel.copyWith(color: secondaryText),
    );
  }

  static TextStyle _sora({
    required double fontSize,
    required FontWeight fontWeight,
    required double height,
    required double letterSpacing,
  }) {
    if (!GoogleFonts.config.allowRuntimeFetching) {
      return TextStyle(
        fontFamily: displayFontFamily,
        fontSize: fontSize,
        fontWeight: fontWeight,
        height: height,
        letterSpacing: letterSpacing,
      );
    }
    return GoogleFonts.sora(
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle _plusJakartaSans({
    required double fontSize,
    required FontWeight fontWeight,
    required double height,
    required double letterSpacing,
  }) {
    if (!GoogleFonts.config.allowRuntimeFetching) {
      return TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: fontSize,
        fontWeight: fontWeight,
        height: height,
        letterSpacing: letterSpacing,
      );
    }
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
    );
  }
}

/// Semantic Servio text role shortcuts on [TextTheme] (`context.servioText.h1`, etc.).
extension ServioTextThemeExtension on TextTheme {
  TextStyle get displayHero => displayLarge ?? AppTypography.displayHero;
  TextStyle get h1 => headlineLarge ?? AppTypography.h1;
  TextStyle get h2 => headlineMedium ?? AppTypography.h2;
  TextStyle get h3 => titleMedium ?? AppTypography.h3;
  TextStyle get bodyPrimary => bodyLarge ?? AppTypography.bodyPrimary;
  TextStyle get bodySecondary => bodyMedium ?? AppTypography.bodySecondary;
  TextStyle get caption => bodySmall ?? AppTypography.caption;
  TextStyle get microLabel => labelSmall ?? AppTypography.microLabel;
}
