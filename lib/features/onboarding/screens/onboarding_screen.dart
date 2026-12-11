import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../models/onboarding_slide_model.dart';
import '../widgets/onboarding_backdrop.dart';
import '../widgets/onboarding_bottom_actions.dart';
import '../widgets/onboarding_slide_card.dart';
import '../widgets/onboarding_start_sheet.dart';

/// Elegant vector-illustrated onboarding: gradient wash, floating illustration,
/// short copy, Next capsule, and a quiet Skip beneath it.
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

  Future<void> _handleNext() async {
    if (_currentIndex < OnboardingSlideModel.slides.length - 1) {
      _animateToSlide(_currentIndex + 1);
      return;
    }
    AppMotion.mediumHaptic();
    final action = await OnboardingStartSheet.show(context);
    if (action == null || !mounted) return;
    await widget.session.markOnboardingSeen();
    if (!mounted) return;
    switch (action) {
      case OnboardingStartAction.login:
        Navigator.of(context).pushNamed(RouteNames.login);
      case OnboardingStartAction.register:
        Navigator.of(context).pushNamed(RouteNames.register);
      case OnboardingStartAction.guest:
        await widget.session.enterGuestMode();
        if (!mounted) return;
        Navigator.of(context).pushReplacementNamed(RouteNames.customerShell);
      case OnboardingStartAction.worker:
        Navigator.of(context).pushNamed(RouteNames.workerInvitation);
    }
  }

  Future<void> _skip() async {
    await widget.session.markOnboardingSeen();
    await widget.session.enterGuestMode();
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(RouteNames.customerShell);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;
    final slides = OnboardingSlideModel.slides;
    final activeIndex = _pageOffset.round().clamp(0, slides.length - 1);
    final nextIndex = (_pageOffset + 1).round().clamp(0, slides.length - 1);

    return Scaffold(
      backgroundColor: colors.pageCanvas(isDark),
      body: Stack(
        children: [
          OnboardingBackdrop(
            fromAccent: slides[activeIndex].accent,
            toAccent: slides[nextIndex].accent,
            blend: (_pageOffset - _pageOffset.floorToDouble()).clamp(0.0, 1.0),
          ),
          SafeArea(
            child: Column(
              children: [
                const _OnboardingTopBar(brandName: AppConstants.brandName),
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
                        isActive: index == activeIndex,
                      );
                    },
                  ),
                ),
                OnboardingBottomActions(
                  slideCount: slides.length,
                  currentIndex: _currentIndex,
                  onSelectSlide: _animateToSlide,
                  onNextSlide: _handleNext,
                  onSkip: _skip,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingTopBar extends StatelessWidget {
  const _OnboardingTopBar({required this.brandName});

  final String brandName;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          Image.asset(
            'assets/images/logo_servio.png',
            width: 26,
            height: 26,
            fit: BoxFit.contain,
            semanticLabel: 'Logo $brandName',
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            brandName,
            style: context.servioText.h3.copyWith(
              color: isDark ? colors.primaryBright : colors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
