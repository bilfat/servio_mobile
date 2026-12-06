import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/fly_to_cart_overlay.dart';
import '../../../shared/widgets/servio_count_badge.dart';

/// Bounce-reactive Cart [IconButton] for discovery [FocusedPageScaffold] app bars.
///
/// Attaches [cartKey] as the target anchor for [FlyToCartOverlay] and triggers
/// a short scale bounce whenever [bounceListenable] (defaulting to
/// [FlyToCartOverlay.cartBounceTick]) notifies.
class DiscoveryCartActionButton extends StatefulWidget {
  const DiscoveryCartActionButton({
    super.key,
    required this.cartKey,
    required this.count,
    required this.onPressed,
    this.bounceListenable,
  });

  final GlobalKey cartKey;
  final int count;
  final VoidCallback onPressed;
  final ValueListenable<int>? bounceListenable;

  @override
  State<DiscoveryCartActionButton> createState() =>
      _DiscoveryCartActionButtonState();
}

class _DiscoveryCartActionButtonState extends State<DiscoveryCartActionButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  ValueListenable<int> get _listenable =>
      widget.bounceListenable ?? FlyToCartOverlay.cartBounceTick;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.24)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.24, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOutCubic)),
        weight: 55,
      ),
    ]).animate(_controller);
    _listenable.addListener(_handleBounce);
  }

  @override
  void didUpdateWidget(covariant DiscoveryCartActionButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldListenable =
        oldWidget.bounceListenable ?? FlyToCartOverlay.cartBounceTick;
    if (oldListenable != _listenable) {
      oldListenable.removeListener(_handleBounce);
      _listenable.addListener(_handleBounce);
    }
  }

  @override
  void dispose() {
    _listenable.removeListener(_handleBounce);
    _controller.dispose();
    super.dispose();
  }

  void _handleBounce() {
    if (!mounted || AppMotion.shouldReduceMotion(context)) {
      return;
    }
    _controller.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return ScaleTransition(
      scale: _scale,
      child: KeyedSubtree(
        key: widget.cartKey,
        child: IconButton(
          onPressed: widget.onPressed,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          tooltip: 'Keranjang',
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(
                PhosphorIconsRegular.shoppingCartSimple,
                size: 20,
                color: colors.textPrimary,
              ),
              if (widget.count > 0)
                Positioned(
                  right: -6,
                  top: -6,
                  child: ServioCountBadge(count: widget.count),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
