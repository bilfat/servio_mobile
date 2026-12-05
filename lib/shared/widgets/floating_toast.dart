import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import 'glass_container.dart';

/// Semantic severity type for [FloatingToast].
enum ToastType { info, success, warning, error }

/// Pill-shaped floating alert positioned above the Telegram bottom bar (`design.md` 10.4).
class FloatingToast {
  const FloatingToast._();

  static OverlayEntry? _activeEntry;

  /// Displays a floating toast pill that auto-dismisses after [duration] (default 3s).
  static void show(
    BuildContext context, {
    required String message,
    ToastType type = ToastType.info,
    Duration duration = const Duration(seconds: 3),
    double? bottomMargin,
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    dismiss();

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (overlayContext) => _FloatingToastOverlay(
        message: message,
        type: type,
        duration: duration,
        bottomMargin:
            bottomMargin ?? AppSpacing.bottomNavClearance(overlayContext),
        onDismissed: () {
          if (_activeEntry == entry) {
            _activeEntry = null;
          }
          if (entry.mounted) {
            entry.remove();
          }
        },
      ),
    );

    _activeEntry = entry;
    overlay.insert(entry);
  }

  /// Immediately dismisses any currently visible floating toast.
  static void dismiss() {
    final current = _activeEntry;
    _activeEntry = null;
    if (current != null && current.mounted) {
      current.remove();
    }
  }
}

class _FloatingToastOverlay extends StatefulWidget {
  const _FloatingToastOverlay({
    required this.message,
    required this.type,
    required this.duration,
    required this.bottomMargin,
    required this.onDismissed,
  });

  final String message;
  final ToastType type;
  final Duration duration;
  final double bottomMargin;
  final VoidCallback onDismissed;

  @override
  State<_FloatingToastOverlay> createState() => _FloatingToastOverlayState();
}

class _FloatingToastOverlayState extends State<_FloatingToastOverlay> {
  Timer? _autoDismissTimer;
  Timer? _exitTimer;
  bool _visible = false;
  bool _isDismissing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _visible = true);
      }
    });
    _autoDismissTimer = Timer(widget.duration, _dismiss);
  }

  void _dismiss() {
    if (!mounted || _isDismissing) return;
    _isDismissing = true;
    _autoDismissTimer?.cancel();
    _autoDismissTimer = null;
    setState(() => _visible = false);
    final exitDelay = AppMotion.resolveDuration(context, AppMotion.fast);
    if (exitDelay == Duration.zero) {
      widget.onDismissed();
      return;
    }
    _exitTimer?.cancel();
    _exitTimer = Timer(exitDelay, () {
      if (mounted) {
        widget.onDismissed();
      }
    });
  }

  @override
  void dispose() {
    _autoDismissTimer?.cancel();
    _exitTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final meta = _resolveMeta(colors, widget.type);
    final animDuration = AppMotion.resolveDuration(context, AppMotion.fast);

    return Positioned(
      left: AppSpacing.lg,
      right: AppSpacing.lg,
      bottom: widget.bottomMargin,
      child: IgnorePointer(
        ignoring: !_visible,
        child: Center(
          child: AnimatedOpacity(
            opacity: _visible ? 1.0 : 0.0,
            duration: animDuration,
            curve: AppMotion.easeFast,
            child: AnimatedSlide(
              offset: _visible ? Offset.zero : const Offset(0, 0.25),
              duration: animDuration,
              curve: AppMotion.easeFast,
              child: Material(
                color: Colors.transparent,
                child: GestureDetector(
                  onTap: _dismiss,
                  child: GlassContainer(
                    tier: GlassTier.frosted,
                    borderRadius: AppRadius.pillAll,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(meta.icon, size: 20, color: meta.color),
                        const SizedBox(width: AppSpacing.sm),
                        Flexible(
                          child: Text(
                            widget.message,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: context.servioText.bodySecondary.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  ({IconData icon, Color color}) _resolveMeta(
    ServioColorTokens colors,
    ToastType type,
  ) {
    return switch (type) {
      ToastType.info => (
        icon: PhosphorIconsFill.info,
        color: colors.primaryBright,
      ),
      ToastType.success => (
        icon: PhosphorIconsFill.checkCircle,
        color: colors.success,
      ),
      ToastType.warning => (
        icon: PhosphorIconsFill.warning,
        color: colors.warning,
      ),
      ToastType.error => (
        icon: PhosphorIconsFill.xCircle,
        color: colors.error,
      ),
    };
  }
}
