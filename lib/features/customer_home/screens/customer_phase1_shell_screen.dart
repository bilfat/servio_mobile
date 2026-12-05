import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../shared/layouts/customer_shell_scaffold.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/shopee_top_header.dart';
import '../../../shared/widgets/status_badge.dart';
import '../widgets/customer_phase1_account_tab.dart';
import '../widgets/customer_phase1_home_tab.dart';

/// Phase 1 5-tab Customer shell preview with Telegram bottom bar and Theme Switcher.
class CustomerPhase1ShellScreen extends StatefulWidget {
  const CustomerPhase1ShellScreen({
    super.key,
    required this.session,
    this.themeController,
    this.initialTabIndex = 0,
  });

  final AppSessionController session;
  final ThemeController? themeController;
  final int initialTabIndex;

  @override
  State<CustomerPhase1ShellScreen> createState() =>
      _CustomerPhase1ShellScreenState();
}

class _CustomerPhase1ShellScreenState extends State<CustomerPhase1ShellScreen> {
  late int _currentIndex;
  ThemeController? _ownedThemeController;

  ThemeController get _themeController =>
      widget.themeController ?? (_ownedThemeController ??= ThemeController());

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTabIndex.clamp(0, 4);
  }

  @override
  void dispose() {
    _ownedThemeController?.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    await widget.session.logout();
    if (!mounted) return;
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(RouteNames.login, (_) => false);
  }

  void _showPhaseHint(String feature) {
    FloatingToast.show(
      context,
      message: '$feature akan diaktifkan lengkap pada fase berikutnya.',
      type: ToastType.info,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.session,
      builder: (context, _) {
        final isGuest = widget.session.isGuest;
        final body = switch (_currentIndex) {
          0 => CustomerPhase1HomeTab(
            session: widget.session,
            onOpenLogin: () =>
                Navigator.of(context).pushNamed(RouteNames.login),
            onOpenAiTab: () => setState(() => _currentIndex = 1),
          ),
          1 => _CustomerTabPreview(
            title: 'Tanya AI (Smart Discovery)',
            badge: 'Asisten Diagnosa Multimodal',
            description: isGuest
                ? 'Masuk sebagai Pelanggan untuk mengirim keluhan teks, foto, dan video kerusakan ke AI Servio.'
                : 'Kirim keluhan, foto, atau video perangkat Anda untuk estimasi kerusakan dan rekomendasi katalog.',
            icon: PhosphorIconsFill.sparkle,
            actionLabel: isGuest ? 'Masuk / Daftar Pelanggan' : null,
            onAction: isGuest
                ? () => Navigator.of(context).pushNamed(RouteNames.login)
                : null,
          ),
          2 => _CustomerTabPreview(
            title: 'Pesanan Saya',
            badge: 'Order Jasa & Order Barang',
            description: isGuest
                ? 'Masuk untuk melacak order servis teknisi dan pengiriman sparepart Anda.'
                : 'Belum ada pesanan aktif pada simulasi Phase 1.',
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
          onTabTap: (index) => setState(() => _currentIndex = index),
          navItems: CustomerShellScaffold.defaultNavItems(
            activeOrdersCount: isGuest ? 0 : 1,
            unreadNotifCount: isGuest ? 0 : 2,
            accountActionDot: isGuest,
          ),
          topHeader: _currentIndex == 0
              ? ShopeeTopHeader(
                  locationLabel: 'Jakarta Selatan (GPS Aktif)',
                  cartCount: isGuest ? 0 : 2,
                  chatUnreadCount: isGuest ? 0 : 1,
                  onSearchTap: () => _showPhaseHint('Pencarian Katalog'),
                  onAiCameraTap: () => setState(() => _currentIndex = 1),
                  onCartTap: () => _showPhaseHint('Keranjang Belanja'),
                  onChatTap: () => _showPhaseHint('Inbox Chat'),
                  onLocationTap: () => _showPhaseHint('Pemilih Lokasi GPS'),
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
