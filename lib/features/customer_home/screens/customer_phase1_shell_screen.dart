import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/state/cart_controller.dart';
import '../../../core/state/location_controller.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../shared/layouts/customer_shell_scaffold.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/shopee_top_header.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../ai_diagnosis/controllers/ai_diagnosis_controller.dart';
import '../../ai_diagnosis/screens/ai_discovery_tab.dart';
import '../../location/widgets/location_picker_sheet.dart';
import '../widgets/customer_phase1_account_tab.dart';
import 'customer_home_tab.dart';

/// Persistent 5-tab Customer shell integrating Super-Home, Location, Cart, and Theme Switcher.
class CustomerPhase1ShellScreen extends StatefulWidget {
  const CustomerPhase1ShellScreen({
    super.key,
    required this.session,
    this.themeController,
    this.locationController,
    this.cartController,
    this.aiController,
    this.initialTabIndex = 0,
    this.initialAiQuery,
  });

  final AppSessionController session;
  final ThemeController? themeController;
  final LocationController? locationController;
  final CartController? cartController;
  final AiDiagnosisController? aiController;
  final int initialTabIndex;
  final String? initialAiQuery;

  @override
  State<CustomerPhase1ShellScreen> createState() =>
      _CustomerPhase1ShellScreenState();
}

class _CustomerPhase1ShellScreenState extends State<CustomerPhase1ShellScreen> {
  late int _currentIndex;
  String? _pendingAiQuery;
  ThemeController? _ownedThemeController;
  LocationController? _ownedLocationController;
  CartController? _ownedCartController;
  AiDiagnosisController? _ownedAiController;

  ThemeController get _themeController =>
      widget.themeController ?? (_ownedThemeController ??= ThemeController());

  LocationController get _locationController =>
      widget.locationController ??
      (_ownedLocationController ??= LocationController());

  CartController get _cartController =>
      widget.cartController ?? (_ownedCartController ??= CartController());

  AiDiagnosisController get _aiController =>
      widget.aiController ?? (_ownedAiController ??= AiDiagnosisController());

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTabIndex.clamp(0, 4);
    _pendingAiQuery = widget.initialAiQuery;
  }

  @override
  void dispose() {
    _ownedThemeController?.dispose();
    _ownedLocationController?.dispose();
    _ownedCartController?.dispose();
    _ownedAiController?.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    _cartController.clear();
    await widget.session.logout();
    if (!mounted) return;
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(RouteNames.login, (_) => false);
  }

  void _navigateToHomeTab() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.popUntil((route) => route.isFirst);
      return;
    }
    setState(() {
      _pendingAiQuery = null;
      _currentIndex = 0;
    });
  }

  Future<void> _openLocationPicker() {
    return LocationPickerSheet.show(
      context,
      locationController: _locationController,
      isCustomer: !widget.session.isGuest,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.session,
        _locationController,
        _cartController,
      ]),
      builder: (context, _) {
        final isGuest = widget.session.isGuest;
        final activeLocation = _locationController.activeLocation;

        final body = switch (_currentIndex) {
          0 => CustomerHomeTab(
            session: widget.session,
            locationController: _locationController,
            cartController: _cartController,
            onOpenAiTab: () => setState(() => _currentIndex = 1),
            onOpenAiWithQuery: (query) => setState(() {
              _pendingAiQuery = query;
              _currentIndex = 1;
            }),
            onOpenOrdersTab: () => setState(() => _currentIndex = 2),
            onOpenLocationPicker: _openLocationPicker,
          ),
          1 => AiDiscoveryTab(
            session: widget.session,
            controller: _aiController,
            initialQuery: _pendingAiQuery,
            onInitialQueryConsumed: () {
              if (mounted && _pendingAiQuery != null) {
                setState(() => _pendingAiQuery = null);
              }
            },
            onBackToHome: _navigateToHomeTab,
          ),
          2 => _CustomerTabPreview(
            title: 'Pesanan Saya',
            badge: 'Order Jasa & Order Barang',
            description: isGuest
                ? 'Masuk untuk melacak order servis teknisi dan pengiriman sparepart Anda.'
                : 'Pantau jadwal teknisi, estimasi biaya, dan status pengiriman sparepart Anda.',
            icon: PhosphorIconsFill.receipt,
            actionLabel: isGuest ? 'Masuk untuk Lihat Pesanan' : null,
            onAction: isGuest
                ? () => Navigator.of(context).pushNamed(RouteNames.login)
                : null,
          ),
          3 => _CustomerTabPreview(
            title: 'Pusat Notifikasi',
            badge: 'Update Order · Garansi · S-Pay',
            description: isGuest
                ? 'Masuk untuk menerima pembaruan status teknisi, klaim garansi, dan pengingat perawatan.'
                : 'Semua notifikasi terbaru Anda sudah terbaca.',
            icon: PhosphorIconsFill.bell,
            actionLabel: isGuest ? 'Masuk untuk Lihat Notifikasi' : null,
            onAction: isGuest
                ? () => Navigator.of(context).pushNamed(RouteNames.login)
                : null,
          ),
          _ => CustomerPhase1AccountTab(
            session: widget.session,
            themeController: _themeController,
            onLogin: () => Navigator.of(context).pushNamed(RouteNames.login),
            onRegister: () =>
                Navigator.of(context).pushNamed(RouteNames.register),
            onLogout: _logout,
          ),
        };

        return CustomerShellScaffold(
          currentIndex: _currentIndex,
          onTabTap: (index) {
            if (index == 0 && Navigator.of(context).canPop()) {
              _navigateToHomeTab();
              return;
            }
            setState(() {
              if (index != 1) {
                _pendingAiQuery = null;
              }
              _currentIndex = index;
            });
          },
          navItems: CustomerShellScaffold.defaultNavItems(
            activeOrdersCount: isGuest ? 0 : 1,
            unreadNotifCount: isGuest ? 0 : 2,
            accountActionDot: isGuest,
          ),
          topHeader: _currentIndex == 0
              ? ShopeeTopHeader(
                  locationLabel: activeLocation.label,
                  cartCount: _cartController.totalItemCount,
                  chatUnreadCount: isGuest ? 0 : 1,
                  onSearchTap: () =>
                      Navigator.of(context).pushNamed(RouteNames.search),
                  onAiCameraTap: () => setState(() => _currentIndex = 1),
                  onCartTap: () =>
                      Navigator.of(context).pushNamed(RouteNames.cart),
                  onChatTap: () =>
                      Navigator.of(context).pushNamed(RouteNames.chat),
                  onLocationTap: _openLocationPicker,
                )
              : null,
          body: body,
        );
      },
    );
  }
}

class _CustomerTabPreview extends StatelessWidget {
  const _CustomerTabPreview({
    required this.title,
    required this.badge,
    required this.description,
    required this.icon,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String badge;
  final String description;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xl,
          AppSpacing.lg,
          AppSpacing.bottomNavClearance(context),
        ),
        children: [
          GlassContainer(
            tier: GlassTier.solid,
            padding: AppSpacing.heroPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusBadge(
                  label: badge,
                  icon: icon,
                  tone: StatusBadgeTone.primary,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  title,
                  style: context.servioText.h1.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  description,
                  style: context.servioText.bodySecondary.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  ServioButton.primary(
                    label: actionLabel!,
                    useBrandGradient: true,
                    onPressed: onAction,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
