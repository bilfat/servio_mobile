import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/router/route_guards.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../widgets/splash_footer_badge.dart';
import '../widgets/splash_logo_animator.dart';

/// Initial launch screen that animates Servio branding and routes based on session state.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.session,
    this.minimumDisplayDuration = const Duration(milliseconds: 1800),
  });

  final AppSessionController session;
  final Duration minimumDisplayDuration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _minimumTimer;
  bool _timerCompleted = false;
  bool _sessionLoaded = false;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _startInitialization();
  }

  void _startInitialization() {
    _minimumTimer = Timer(widget.minimumDisplayDuration, () {
      _timerCompleted = true;
      _tryNavigate();
    });

    widget.session.loadInitialState().whenComplete(() {
      if (!mounted) return;
      _sessionLoaded = true;
      _tryNavigate();
    });
  }

  void _tryNavigate() {
    if (!mounted || _hasNavigated || !_timerCompleted || !_sessionLoaded) {
      return;
    }
    _hasNavigated = true;
    final targetRoute = RouteGuards.resolveInitialRoute(widget.session);
    Navigator.of(context).pushReplacementNamed(targetRoute);
  }

  @override
  void dispose() {
    _minimumTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;

    return Scaffold(
      backgroundColor: colors.background,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0.0, -0.15),
            radius: 0.95,
            colors: [
              isDark
                  ? colors.primary.withValues(alpha: 0.24)
                  : colors.sky.withValues(alpha: 0.65),
              colors.background,
            ],
          ),
        ),
        child: const SafeArea(
          child: Column(
            children: [
              Spacer(),
              Center(child: SplashLogoAnimator()),
              Spacer(),
              SplashFooterBadge(),
            ],
          ),
        ),
      ),
    );
  }
}
