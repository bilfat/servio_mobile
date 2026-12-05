import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';

/// Visual variant for [ServioButton].
enum ServioButtonVariant {
  primary,
  secondary,
  outline,
  workerHighContrast,
}

/// Outdoor high-contrast fill tone for [ServioButton.workerHighContrast].
enum WorkerButtonTone {
  primary,
  success,
  warning,
}

/// Standard Servio button with 48dp+ touch target, loading state, and press scale.
class ServioButton extends StatefulWidget {
  const ServioButton.primary({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.isExpanded = true,
    this.useBrandGradient = false,
  }) : variant = ServioButtonVariant.primary,
       workerTone = WorkerButtonTone.primary;

  const ServioButton.secondary({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.isExpanded = true,
  }) : variant = ServioButtonVariant.secondary,
       workerTone = WorkerButtonTone.primary,
       useBrandGradient = false;

  const ServioButton.outline({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.isExpanded = true,
  }) : variant = ServioButtonVariant.outline,
       workerTone = WorkerButtonTone.primary,
       useBrandGradient = false;

  const ServioButton.workerHighContrast({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.isExpanded = true,
    this.workerTone = WorkerButtonTone.primary,
  }) : variant = ServioButtonVariant.workerHighContrast,
       useBrandGradient = false;

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool isExpanded;
  final bool useBrandGradient;
  final ServioButtonVariant variant;
  final WorkerButtonTone workerTone;

  @override
  State<ServioButton> createState() => _ServioButtonState();
}

class _ServioButtonState extends State<ServioButton> {
  bool _pressed = false;

  bool get _isEnabled => widget.onPressed != null && !widget.isLoading;

  void _handleTap() {
    if (!_isEnabled) return;
    if (widget.variant == ServioButtonVariant.workerHighContrast) {
      AppMotion.mediumHaptic();
    } else {
      AppMotion.lightHaptic();
    }
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;
    final style = _resolveColors(colors, isDark);
    final duration = AppMotion.resolveDuration(context, AppMotion.instant);

    final content = Row(
      mainAxisSize: widget.isExpanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.isLoading) ...[
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(style.foreground),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
        ] else if (widget.icon != null) ...[
          Icon(widget.icon, size: 18, color: style.foreground),
          const SizedBox(width: AppSpacing.sm),
        ],
        Flexible(
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.servioText.bodyPrimary.copyWith(
              color: style.foreground,
              fontWeight:
                  widget.variant == ServioButtonVariant.workerHighContrast
                  ? FontWeight.w700
                  : FontWeight.w600,
            ),
          ),
        ),
      ],
    );

    final useGradient =
        widget.variant == ServioButtonVariant.primary &&
        widget.useBrandGradient &&
        _isEnabled;

    return AnimatedScale(
      scale: _pressed && _isEnabled ? 0.97 : 1.0,
      duration: duration,
      curve: AppMotion.easeInstant,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
        child: Material(
          color: Colors.transparent,
          borderRadius: AppRadius.inputAll,
          child: Ink(
            decoration: BoxDecoration(
              color: useGradient ? null : style.background,
              gradient: useGradient ? ServioColorTokens.brandGradient : null,
              borderRadius: AppRadius.inputAll,
              border: style.borderColor != null
                  ? Border.all(color: style.borderColor!, width: 1.2)
                  : null,
            ),
            child: InkWell(
              onTap: _isEnabled ? _handleTap : null,
              onHighlightChanged: (value) {
                if (_pressed != value) {
                  setState(() => _pressed = value);
                }
              },
              borderRadius: AppRadius.inputAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: AppSpacing.md,
                ),
                child: content,
              ),
            ),
          ),
        ),
      ),
    );
  }

  ({Color background, Color foreground, Color? borderColor}) _resolveColors(
    ServioColorTokens colors,
    bool isDark,
  ) {
    if (!_isEnabled) {
      return (
        background: colors.surfaceSoft,
        foreground: colors.textDisabled,
        borderColor: widget.variant == ServioButtonVariant.outline
            ? colors.border
            : null,
      );
    }

    return switch (widget.variant) {
      ServioButtonVariant.primary => (
        background: colors.primary,
        foreground: ServioColorTokens.onPrimary,
        borderColor: null,
      ),
      ServioButtonVariant.secondary => (
        background: colors.secondary,
        foreground: ServioColorTokens.onPrimary,
        borderColor: null,
      ),
      ServioButtonVariant.outline => (
        background: colors.surfaceCard,
        foreground: isDark ? colors.primaryBright : colors.primary,
        borderColor: colors.border,
      ),
      ServioButtonVariant.workerHighContrast => () {
        final bg = switch (widget.workerTone) {
          WorkerButtonTone.primary => colors.primary,
          WorkerButtonTone.success => colors.success,
          WorkerButtonTone.warning => colors.warning,
        };
        final fg =
            ThemeData.estimateBrightnessForColor(bg) == Brightness.light
            ? ServioColorTokens.light.textPrimary
            : ServioColorTokens.onPrimary;
        return (background: bg, foreground: fg, borderColor: null);
      }(),
    };
  }
}
