import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../models/onboarding_slide_model.dart';
import '../widgets/onboarding_bottom_actions.dart';
import '../widgets/onboarding_slide_card.dart';

/// Interactive 5-slide Onboarding screen with 3D/isometric stage and Gojek-inspired CTAs.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.session});

  final AppSessionController session;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final PageController _pageController;
  int _currentIndex = 0;
  double _pageOffset = 0.0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _pageController.addListener(_handlePageScroll);
  }

  void _handlePageScroll() {
    if (!_pageController.hasClients) return;
    final nextOffset = _pageController.page ?? _currentIndex.toDouble();
    if ((nextOffset - _pageOffset).abs() > 0.001) {
      setState(() => _pageOffset = nextOffset);
    }
  }

  @override
  void dispose() {
    _pageController.removeListener(_handlePageScroll);
    _pageController.dispose();
    super.dispose();
  }

  void _animateToSlide(int index) {
    final target = index.clamp(0, OnboardingSlideModel.slides.length - 1);
    AppMotion.selectionHaptic();
    _pageController.animateToPage(
      target,
      duration: AppMotion.resolveDuration(context, AppMotion.comfort),
      curve: AppMotion.easeDefault,
    );
  }

  Future<void> _skipToGuest() async {
    await widget.session.markOnboardingSeen();
    await widget.session.enterGuestMode();
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(RouteNames.customerShell);
  }

  Future<void> _openRouteAfterOnboarding(String routeName) async {
    await widget.session.markOnboardingSeen();
    if (!mounted) return;
    Navigator.of(context).pushNamed(routeName);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;
    final slides = OnboardingSlideModel.slides;

    return Scaffold(
      backgroundColor: colors.pageCanvas(isDark),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        'assets/images/logo_servio.png',
                        width: 28,
                        height: 28,
                        fit: BoxFit.contain,
                        semanticLabel: 'Logo Servio',
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        AppConstants.brandName,
                        style: context.servioText.h3.copyWith(
                          color: isDark ? colors.primaryBright : colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    child: InkWell(
                      onTap: _skipToGuest,
                      borderRadius: AppRadius.pillAll,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.md,
                        ),
                        child: Text(
                          'Lewati',
                          style: context.servioText.bodySecondary.copyWith(
                            color: colors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: slides.length,
                onPageChanged: (index) {
                  setState(() => _currentIndex = index);
                },
                itemBuilder: (context, index) {
                  return OnboardingSlideCard(
                    slide: slides[index],
                    pageOffset: _pageOffset,
                  );
                },
              ),
            ),
            OnboardingBottomActions(
              slideCount: slides.length,
              currentIndex: _currentIndex,
              onSelectSlide: _animateToSlide,
              onNextSlide: () => _animateToSlide(_currentIndex + 1),
              onLogin: () => _openRouteAfterOnboarding(RouteNames.login),
              onRegister: () => _openRouteAfterOnboarding(RouteNames.register),
              onExploreGuest: _skipToGuest,
              onWorkerInvitation: () =>
                  _openRouteAfterOnboarding(RouteNames.workerInvitation),
            ),
          ],
        ),
      ),
    );
  }
}
