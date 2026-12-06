import 'package:flutter/material.dart';

/// Semantic color tokens for Servio Light and Dark (Deep Navy-Slate) themes.
///
/// Mirrors `docs/design.md` Section 3 & 6 as the single source of truth.
@immutable
class ServioColorTokens extends ThemeExtension<ServioColorTokens> {
  const ServioColorTokens({
    required this.primary,
    required this.primaryDark,
    required this.primaryLight,
    required this.primaryBright,
    required this.secondary,
    required this.secondaryDark,
    required this.secondaryLight,
    required this.sky,
    required this.skyLight,
    required this.ivory,
    required this.ivoryLight,
    required this.background,
    required this.surfaceCard,
    required this.surfaceElevated,
    required this.surfaceSubtle,
    required this.surfaceSoft,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textDisabled,
    required this.success,
    required this.successSubtle,
    required this.warning,
    required this.warningSubtle,
    required this.error,
    required this.errorSubtle,
    required this.info,
    required this.infoSubtle,
    required this.glassFill,
    required this.glassBorder,
  });

  final Color primary;
  final Color primaryDark;
  final Color primaryLight;
  final Color primaryBright;
  final Color secondary;
  final Color secondaryDark;
  final Color secondaryLight;
  final Color sky;
  final Color skyLight;
  final Color ivory;
  final Color ivoryLight;
  final Color background;
  final Color surfaceCard;
  final Color surfaceElevated;
  final Color surfaceSubtle;
  final Color surfaceSoft;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textDisabled;
  final Color success;
  final Color successSubtle;
  final Color warning;
  final Color warningSubtle;
  final Color error;
  final Color errorSubtle;
  final Color info;
  final Color infoSubtle;
  final Color glassFill;
  final Color glassBorder;

  /// Fixed foreground color on filled primary or alert surfaces.
  static const Color onPrimary = Color(0xFFFFFFFF);

  /// Telegram-style notification pill color (stays vivid in both themes).
  static const Color badgeAlert = Color(0xFFF43F5E);

  /// Base blue tint used for Light Mode soft elevation shadows.
  static const Color shadowTint = Color(0xFF0F4C81);

  /// Floating capsule glass fill colors from `design.md` Section 7.1.
  static const Color lightFloatingBarFill = Color.fromRGBO(255, 255, 255, 0.78);
  static const Color darkFloatingBarFill = Color.fromRGBO(22, 32, 53, 0.78);

  /// Active oval pill highlight colors inside the floating bottom bar.
  static const Color lightActivePill = Color.fromRGBO(15, 76, 129, 0.10);
  static const Color darkActivePill = Color.fromRGBO(255, 255, 255, 0.12);

  /// Official 135-degree Servio brand accent gradient (`#F43F5E -> #0F4C81`).
  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF43F5E), Color(0xFF0F4C81)],
  );

  /// Web-faithful S-Pay escrow hero gradient (`#F43F5E -> #6D28D9 -> #0F4C81`).
  static const LinearGradient spayGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF43F5E), Color(0xFF6D28D9), Color(0xFF0F4C81)],
  );

  /// Auth screen curved header gradient (`#0F4C81 -> #1A64A3 -> #F43F5E`).
  static const LinearGradient authHeaderGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0F4C81), Color(0xFF1A64A3), Color(0xFFF43F5E)],
  );

  /// AI Studio accent gradient (`#0F4C81 -> #6D28D9`).
  static const LinearGradient aiStudioGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0F4C81), Color(0xFF6D28D9)],
  );

  /// Resolves the root page canvas so Light Mode sits on `surfaceSubtle` (`#F8FAFC`)
  /// while cards elevate on `#FFFFFF`, and Dark Mode sits on Deep Navy `#090E1A`.
  Color pageCanvas(bool isDark) => isDark ? background : surfaceSubtle;

  /// Returns high-contrast foreground ink ([onPrimary] or dark ink) for a solid [fill]
  /// using WCAG relative luminance so text/icons meet AA (`>= 4.5:1`).
  Color contrastOn(Color fill) {
    final fillLum = fill.computeLuminance();
    final whiteContrast = 1.05 / (fillLum + 0.05);
    if (whiteContrast >= 4.5) {
      return onPrimary;
    }
    final isDark = background.computeLuminance() < 0.5;
    final darkInk = isDark ? background : textPrimary;
    final darkContrast = (fillLum + 0.05) / (darkInk.computeLuminance() + 0.05);
    return darkContrast >= whiteContrast ? darkInk : onPrimary;
  }

  /// Light Mode palette (`design.md` Section 3.1).
  static const ServioColorTokens light = ServioColorTokens(
    primary: Color(0xFF0F4C81),
    primaryDark: Color(0xFF0B3860),
    primaryLight: Color(0xFF1A64A3),
    primaryBright: Color(0xFF0F4C81),
    secondary: Color(0xFFF43F5E),
    secondaryDark: Color(0xFFE11D48),
    secondaryLight: Color(0xFFFB7185),
    sky: Color(0xFFE0F2FE),
    skyLight: Color(0xFFF0F9FF),
    ivory: Color(0xFFFFF8F1),
    ivoryLight: Color(0xFFFFFCF9),
    background: Color(0xFFFFFFFF),
    surfaceCard: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFF8FAFC),
    surfaceSoft: Color(0xFFF1F5F9),
    border: Color(0xFFE2E8F0),
    textPrimary: Color(0xFF172033),
    textSecondary: Color(0xFF64748B),
    textMuted: Color(0xFF94A3B8),
    textDisabled: Color(0xFFCBD5E1),
    success: Color(0xFF10B981),
    successSubtle: Color(0xFFECFDF5),
    warning: Color(0xFFF59E0B),
    warningSubtle: Color(0xFFFFFBEB),
    error: Color(0xFFEF4444),
    errorSubtle: Color(0xFFFEF2F2),
    info: Color(0xFF8B5CF6),
    infoSubtle: Color(0xFFF5F3FF),
    glassFill: Color.fromRGBO(255, 255, 255, 0.78),
    glassBorder: Color.fromRGBO(255, 255, 255, 0.60),
  );

  /// Dark Mode Deep Navy-Slate palette (`design.md` Section 3.2).
  static const ServioColorTokens dark = ServioColorTokens(
    primary: Color(0xFF0F4C81),
    primaryDark: Color(0xFF0B3860),
    primaryLight: Color(0xFF1A64A3),
    primaryBright: Color(0xFF3898EC),
    secondary: Color(0xFFFB7185),
    secondaryDark: Color(0xFFF43F5E),
    secondaryLight: Color(0xFFFDA4AF),
    sky: Color(0xFF102A43),
    skyLight: Color(0xFF162035),
    ivory: Color(0xFF1F1B18),
    ivoryLight: Color(0xFF191716),
    background: Color(0xFF090E1A),
    surfaceCard: Color(0xFF111A2C),
    surfaceElevated: Color(0xFF1A263E),
    surfaceSubtle: Color(0xFF0E1526),
    surfaceSoft: Color(0xFF162035),
    border: Color(0xFF24324D),
    textPrimary: Color(0xFFF8FAFC),
    textSecondary: Color(0xFF94A3B8),
    textMuted: Color(0xFF64748B),
    textDisabled: Color(0xFF475569),
    success: Color(0xFF34D399),
    successSubtle: Color.fromRGBO(52, 211, 153, 0.15),
    warning: Color(0xFFFBBF24),
    warningSubtle: Color.fromRGBO(251, 191, 36, 0.15),
    error: Color(0xFFF87171),
    errorSubtle: Color.fromRGBO(248, 113, 113, 0.15),
    info: Color(0xFFA78BFA),
    infoSubtle: Color.fromRGBO(167, 139, 250, 0.15),
    glassFill: Color.fromRGBO(26, 38, 62, 0.72),
    glassBorder: Color.fromRGBO(255, 255, 255, 0.12),
  );

  @override
  ServioColorTokens copyWith({
    Color? primary,
    Color? primaryDark,
    Color? primaryLight,
    Color? primaryBright,
    Color? secondary,
    Color? secondaryDark,
    Color? secondaryLight,
    Color? sky,
    Color? skyLight,
    Color? ivory,
    Color? ivoryLight,
    Color? background,
    Color? surfaceCard,
    Color? surfaceElevated,
    Color? surfaceSubtle,
    Color? surfaceSoft,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? textDisabled,
    Color? success,
    Color? successSubtle,
    Color? warning,
    Color? warningSubtle,
    Color? error,
    Color? errorSubtle,
    Color? info,
    Color? infoSubtle,
    Color? glassFill,
    Color? glassBorder,
  }) {
    return ServioColorTokens(
      primary: primary ?? this.primary,
      primaryDark: primaryDark ?? this.primaryDark,
      primaryLight: primaryLight ?? this.primaryLight,
      primaryBright: primaryBright ?? this.primaryBright,
      secondary: secondary ?? this.secondary,
      secondaryDark: secondaryDark ?? this.secondaryDark,
      secondaryLight: secondaryLight ?? this.secondaryLight,
      sky: sky ?? this.sky,
      skyLight: skyLight ?? this.skyLight,
      ivory: ivory ?? this.ivory,
      ivoryLight: ivoryLight ?? this.ivoryLight,
      background: background ?? this.background,
      surfaceCard: surfaceCard ?? this.surfaceCard,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      surfaceSoft: surfaceSoft ?? this.surfaceSoft,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      textDisabled: textDisabled ?? this.textDisabled,
      success: success ?? this.success,
      successSubtle: successSubtle ?? this.successSubtle,
      warning: warning ?? this.warning,
      warningSubtle: warningSubtle ?? this.warningSubtle,
      error: error ?? this.error,
      errorSubtle: errorSubtle ?? this.errorSubtle,
      info: info ?? this.info,
      infoSubtle: infoSubtle ?? this.infoSubtle,
      glassFill: glassFill ?? this.glassFill,
      glassBorder: glassBorder ?? this.glassBorder,
    );
  }

  @override
  ServioColorTokens lerp(ThemeExtension<ServioColorTokens>? other, double t) {
    if (other is! ServioColorTokens) return this;
    return ServioColorTokens(
      primary: Color.lerp(primary, other.primary, t)!,
      primaryDark: Color.lerp(primaryDark, other.primaryDark, t)!,
      primaryLight: Color.lerp(primaryLight, other.primaryLight, t)!,
      primaryBright: Color.lerp(primaryBright, other.primaryBright, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      secondaryDark: Color.lerp(secondaryDark, other.secondaryDark, t)!,
      secondaryLight: Color.lerp(secondaryLight, other.secondaryLight, t)!,
      sky: Color.lerp(sky, other.sky, t)!,
      skyLight: Color.lerp(skyLight, other.skyLight, t)!,
      ivory: Color.lerp(ivory, other.ivory, t)!,
      ivoryLight: Color.lerp(ivoryLight, other.ivoryLight, t)!,
      background: Color.lerp(background, other.background, t)!,
      surfaceCard: Color.lerp(surfaceCard, other.surfaceCard, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      surfaceSoft: Color.lerp(surfaceSoft, other.surfaceSoft, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      textDisabled: Color.lerp(textDisabled, other.textDisabled, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSubtle: Color.lerp(successSubtle, other.successSubtle, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSubtle: Color.lerp(warningSubtle, other.warningSubtle, t)!,
      error: Color.lerp(error, other.error, t)!,
      errorSubtle: Color.lerp(errorSubtle, other.errorSubtle, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoSubtle: Color.lerp(infoSubtle, other.infoSubtle, t)!,
      glassFill: Color.lerp(glassFill, other.glassFill, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
    );
  }
}

/// Semantic multi-hue domain palette derived exclusively from [ServioColorTokens].
///
/// Ensures high foreground contrast in both Light and Dark themes without
/// introducing hardcoded hex literals outside `lib/core/theme/`.
class ServioDomainPalette {
  const ServioDomainPalette._();

  /// Resolves background, foreground, and border tokens for [domainOrKey].
  static ({Color background, Color foreground, Color border}) resolve(
    ServioColorTokens colors,
    String domainOrKey,
  ) {
    final isDark = colors.background.computeLuminance() < 0.5;
    final key = domainOrKey.trim().toLowerCase();

    switch (key) {
      case 'repair':
      case 'perbaikan':
      case 'ac':
      case 'elektronik':
        return (
          background: colors.sky,
          foreground: colors.primaryBright,
          border: colors.primaryBright.withValues(alpha: isDark ? 0.34 : 0.24),
        );
      case 'home':
      case 'rumah':
      case 'renovasi':
      case 'listrik':
      case 'plumbing':
        return (
          background: colors.ivory,
          foreground: isDark
              ? colors.warning
              : Color.lerp(colors.warning, colors.textPrimary, 0.44)!,
          border: colors.warning.withValues(alpha: isDark ? 0.34 : 0.32),
        );
      case 'cleaning':
      case 'kebersihan':
      case 'bersih':
        return (
          background: colors.successSubtle,
          foreground: isDark
              ? colors.success
              : Color.lerp(colors.success, colors.textPrimary, 0.42)!,
          border: colors.success.withValues(alpha: isDark ? 0.34 : 0.30),
        );
      case 'maintenance':
      case 'perawatan':
      case 'rutin':
      case 'service':
        return (
          background: colors.infoSubtle,
          foreground: isDark
              ? colors.info
              : Color.lerp(colors.info, colors.textPrimary, 0.22)!,
          border: colors.info.withValues(alpha: isDark ? 0.34 : 0.28),
        );
      case 'environment':
      case 'lingkungan':
      case 'taman':
      case 'pest':
        return (
          background: isDark
              ? Color.lerp(colors.surfaceSoft, colors.success, 0.14)!
              : Color.lerp(colors.successSubtle, colors.sky, 0.5)!,
          foreground: isDark
              ? Color.lerp(colors.success, colors.primaryBright, 0.28)!
              : Color.lerp(
                  Color.lerp(colors.success, colors.primary, 0.35)!,
                  colors.textPrimary,
                  0.35,
                )!,
          border: Color.lerp(colors.border, colors.success, 0.45)!,
        );
      case 'automotive':
      case 'otomotif':
      case 'kendaraan':
      case 'motor':
      case 'mobil':
        return (
          background: colors.errorSubtle,
          foreground: isDark
              ? colors.secondary
              : Color.lerp(colors.secondaryDark, colors.textPrimary, 0.14)!,
          border: colors.secondary.withValues(alpha: isDark ? 0.34 : 0.26),
        );
      case 'sparepart':
      case 'spareparts':
      case 'products':
      case 'product':
      case 'produk':
      case 'barang':
      case 'belanja':
        return (
          background: colors.skyLight,
          foreground: isDark ? colors.primaryBright : colors.primaryLight,
          border: colors.primaryLight.withValues(alpha: isDark ? 0.36 : 0.24),
        );
      case 'all':
      case 'semua':
      default:
        return (
          background: colors.surfaceSoft,
          foreground: colors.textPrimary,
          border: colors.border,
        );
    }
  }
}
