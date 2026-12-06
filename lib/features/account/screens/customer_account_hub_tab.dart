import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_count_badge.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../auth/models/app_user.dart';
import '../controllers/account_hub_controller.dart';
import '../widgets/customer_footer_trust_card.dart';
import '../widgets/shopee_orders_shortcut_card.dart';

/// Complete Shopee-style Tab 5 `Profil` Hub (`Solusi N1`, `/account`).
class CustomerAccountHubTab extends StatelessWidget {
  const CustomerAccountHubTab({
    super.key,
    required this.session,
    this.themeController,
    this.accountController,
    required this.onLogin,
    required this.onRegister,
    required this.onLogout,
    this.onOpenOrdersTab,
    this.onProductOrdersTap,
    this.onServiceOrdersTap,
    this.unpaidCount = 1,
    this.processingCount = 1,
    this.activeDeliveryCount = 2,
    this.reviewCount = 1,
    this.warrantyCount = 2,
    this.productOrderCount,
    this.serviceOrderCount,
    this.unreadNotifCount = 0,
    this.cartCount = 0,
    this.chatUnreadCount = 0,
  });

  final AppSessionController session;
  final ThemeController? themeController;
  final AccountHubController? accountController;
  final VoidCallback onLogin;
  final VoidCallback onRegister;
  final VoidCallback onLogout;
  final VoidCallback? onOpenOrdersTab;
  final VoidCallback? onProductOrdersTap;
  final VoidCallback? onServiceOrdersTap;
  final int unpaidCount;
  final int processingCount;
  final int activeDeliveryCount;
  final int reviewCount;
  final int warrantyCount;
  final int? productOrderCount;
  final int? serviceOrderCount;
  final int unreadNotifCount;
  final int cartCount;
  final int chatUnreadCount;

  void _push(BuildContext context, String route) {
    Navigator.of(context).pushNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        session,
        if (accountController != null) accountController!,
      ]),
      builder: (context, _) {
        final colors = context.servioColors;
        final textTheme = context.servioText;
        final user = session.currentUser;
        final isGuest = session.isGuest;
        final hasNik = user?.nik != null && user!.nik!.trim().isNotEmpty;

        return ListView(
          padding: EdgeInsets.only(
            bottom: AppSpacing.bottomNavClearance(context),
          ),
          children: [
            _ShopeeProfileGradientHeader(
              user: user,
              isGuest: isGuest,
              hasNik: hasNik,
              cartCount: cartCount,
              chatUnreadCount: chatUnreadCount,
              onSettingsTap: () => _push(context, RouteNames.customerSettings),
              onCartTap: () => _push(context, RouteNames.cart),
              onChatTap: () => _push(context, RouteNames.chat),
              onProfileTap: isGuest
                  ? onLogin
                  : () => _push(context, RouteNames.customerProfile),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!isGuest && !hasNik) ...[
                    _NikVerificationNudgeBanner(
                      onTap: () => _push(context, RouteNames.customerProfile),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (isGuest) ...[
                    GlassContainer(
                      tier: GlassTier.solid,
                      borderRadius: AppRadius.cardAll,
                      padding: AppSpacing.cardPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Akses Penuh Layanan & Garansi',
                            style: textTheme.h3.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Masuk atau daftar sekarang untuk memesan jasa teknisi, melacak pengiriman, dan mengelola klaim garansi.',
                            style: textTheme.bodySecondary.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          ServioButton.primary(
                            label: 'Masuk / Daftar Sekarang',
                            useBrandGradient: true,
                            onPressed: onLogin,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          ServioButton.outline(
                            label: 'Daftar Akun Baru',
                            onPressed: onRegister,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ] else ...[
                    ShopeeOrdersShortcutCard(
                      unpaidCount: unpaidCount,
                      processingCount: processingCount,
                      activeDeliveryCount: activeDeliveryCount,
                      reviewCount: reviewCount,
                      warrantyCount: warrantyCount,
                      productOrderCount: productOrderCount,
                      serviceOrderCount: serviceOrderCount,
                      onViewAll:
                          onOpenOrdersTab ??
                          () => _push(context, RouteNames.customerOrders),
                      onProductOrdersTap:
                          onProductOrdersTap ??
                          () => _push(
                            context,
                            RouteNames.customerOrdersWith(domain: 'product'),
                          ),
                      onServiceOrdersTap:
                          onServiceOrdersTap ??
                          () => _push(
                            context,
                            RouteNames.customerOrdersWith(domain: 'service'),
                          ),
                      onWarrantyTap: () => _push(context, RouteNames.warranties),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _NotificationsMenuCard(
                      unreadCount: unreadNotifCount,
                      onTap: () => _push(context, RouteNames.notifications),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _MenuGroupGridSection(
                      sectionKey: const Key('profile_wallet_protection_grid'),
                      title: 'Dompet & Perlindungan',
                      items: [
                        _AccountMenuItem(
                          icon: PhosphorIconsFill.wallet,
                          domainKey: 'ac',
                          title: 'S-Pay Refund',
                          subtitle: 'Saldo refund & cairkan bank',
                          onTap: () => _push(context, RouteNames.spay),
                        ),
                        _AccountMenuItem(
                          icon: PhosphorIconsFill.coins,
                          domainKey: 'appliance',
                          title: 'Servio Koin & Voucher',
                          subtitle: 'Klaim promo & tier loyalitas',
                          onTap: () => _push(context, RouteNames.loyalty),
                        ),
                        _AccountMenuItem(
                          icon: PhosphorIconsFill.shieldCheck,
                          domainKey: 'plumbing',
                          title: 'Pusat Garansi & Komplain',
                          subtitle: 'Klaim, retur & pantau SLA 72j',
                          badgeCount: warrantyCount,
                          onTap: () => _push(context, RouteNames.warranties),
                        ),
                        _AccountMenuItem(
                          icon: PhosphorIconsFill.scales,
                          domainKey: 'automotive',
                          title: 'Pusat Mediasi & Sengketa',
                          subtitle: 'Mediasi 3 pihak & escrow aman',
                          onTap: () => _push(
                            context,
                            RouteNames.complaintDetail('disp-901'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _MenuGroupGridSection(
                      sectionKey: const Key('profile_activity_settings_grid'),
                      title: 'Aktivitas & Pengaturan Akun',
                      items: [
                        _AccountMenuItem(
                          icon: PhosphorIconsFill.calendarCheck,
                          domainKey: 'environment',
                          title: 'Perawatan Berkala',
                          subtitle:
                              accountController != null &&
                                  accountController!.overdueMaintenanceCount > 0
                              ? '${accountController!.overdueMaintenanceCount} aset jatuh tempo'
                              : 'Jadwal servis rutin aset',
                          badgeCount:
                              accountController?.overdueMaintenanceCount ?? 0,
                          onTap: () => _push(context, RouteNames.maintenance),
                        ),
                        _AccountMenuItem(
                          icon: PhosphorIconsFill.bookBookmark,
                          domainKey: 'ac',
                          title: 'Buku Logbook Servis',
                          subtitle: 'Riwayat perbaikan & ekspor',
                          onTap: () => _push(context, RouteNames.history),
                        ),
                        _AccountMenuItem(
                          icon: PhosphorIconsFill.heart,
                          domainKey: 'automotive',
                          title: 'Favorit',
                          subtitle: 'Layanan & produk simpanan',
                          onTap: () => _push(context, RouteNames.favorites),
                        ),
                        _AccountMenuItem(
                          icon: PhosphorIconsFill.sparkle,
                          domainKey: 'maintenance',
                          title: 'Rekomendasi Cerdas',
                          subtitle: 'Saran perawatan hemat',
                          onTap: () =>
                              _push(context, RouteNames.recommendations),
                        ),
                        _AccountMenuItem(
                          icon: PhosphorIconsFill.userList,
                          domainKey: 'sparepart',
                          title: 'Profil & Buku Alamat Saya',
                          subtitle: 'Identitas, NIK & alamat',
                          onTap: () =>
                              _push(context, RouteNames.customerProfile),
                        ),
                        _AccountMenuItem(
                          icon: PhosphorIconsFill.lockKey,
                          domainKey: 'electrical',
                          title: 'Keamanan & Sesi Perangkat',
                          subtitle: 'Ubah sandi & sesi aktif',
                          onTap: () => _push(context, RouteNames.security),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  _MenuGroupGridSection(
                    sectionKey: const Key('profile_help_guide_grid'),
                    title: 'Bantuan & Panduan SERVIO',
                    items: [
                      _AccountMenuItem(
                        icon: PhosphorIconsFill.lifebuoy,
                        domainKey: 'ac',
                        title: 'Pusat Bantuan 24/7',
                        subtitle: 'Cari solusi & tim dukungan',
                        onTap: () => _push(context, RouteNames.support),
                      ),
                      _AccountMenuItem(
                        icon: PhosphorIconsFill.compass,
                        domainKey: 'plumbing',
                        title: 'Cara Kerja & SOP',
                        subtitle: '4 langkah perlindungan Servio',
                        onTap: () => _push(context, RouteNames.howItWorks),
                      ),
                      _AccountMenuItem(
                        icon: PhosphorIconsFill.question,
                        domainKey: 'maintenance',
                        title: 'FAQ & Perlindungan',
                        subtitle: 'Garansi, escrow & sparepart',
                        onTap: () => _push(context, RouteNames.faq),
                      ),
                      _AccountMenuItem(
                        icon: PhosphorIconsFill.headset,
                        domainKey: 'environment',
                        title: 'Hubungi Kami',
                        subtitle: 'Kirim tiket ke layanan resmi',
                        onTap: () => _push(context, RouteNames.contact),
                      ),
                    ],
                  ),
                  if (!isGuest) ...[
                    const SizedBox(height: AppSpacing.lg),
                    ServioButton.outline(
                      label: 'Keluar Akun',
                      icon: PhosphorIconsRegular.signOut,
                      onPressed: onLogout,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  const CustomerFooterTrustCard(),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ShopeeProfileGradientHeader extends StatelessWidget {
  const _ShopeeProfileGradientHeader({
    required this.user,
    required this.isGuest,
    required this.hasNik,
    required this.cartCount,
    required this.chatUnreadCount,
    required this.onSettingsTap,
    required this.onCartTap,
    required this.onChatTap,
    required this.onProfileTap,
  });

  final AppUser? user;
  final bool isGuest;
  final bool hasNik;
  final int cartCount;
  final int chatUnreadCount;
  final VoidCallback onSettingsTap;
  final VoidCallback onCartTap;
  final VoidCallback onChatTap;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.servioText;
    final avatarLabel = user?.avatarLabel;

    return Container(
      decoration: const BoxDecoration(
        gradient: ServioColorTokens.spayGradient,
        borderRadius: AppRadius.headerBottom,
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.sm,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Profil Saya',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.h3.copyWith(
                        color: ServioColorTokens.onPrimary,
                      ),
                    ),
                  ),
                  _HeaderGradientActionIcon(
                    buttonKey: const Key('profile_settings_btn'),
                    icon: PhosphorIconsRegular.gearSix,
                    tooltip: 'Pengaturan',
                    onTap: onSettingsTap,
                  ),
                  _HeaderGradientActionIcon(
                    icon: PhosphorIconsRegular.shoppingCart,
                    tooltip: 'Keranjang',
                    badgeCount: cartCount,
                    onTap: onCartTap,
                  ),
                  _HeaderGradientActionIcon(
                    icon: PhosphorIconsRegular.chatCircleDots,
                    tooltip: 'Chat',
                    badgeCount: chatUnreadCount,
                    onTap: onChatTap,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: InkWell(
                  key: const Key('profile_header_edit_tap'),
                  onTap: onProfileTap,
                  borderRadius: AppRadius.cardAll,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: ServioColorTokens.onPrimary.withValues(
                                alpha: 0.65,
                              ),
                              width: 1.5,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 26,
                            backgroundColor: ServioColorTokens.onPrimary
                                .withValues(alpha: 0.18),
                            child: avatarLabel != null
                                ? Text(
                                    avatarLabel
                                        .substring(
                                          0,
                                          avatarLabel.length >= 2 ? 2 : 1,
                                        )
                                        .toUpperCase(),
                                    style: textTheme.bodyPrimary.copyWith(
                                      color: ServioColorTokens.onPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  )
                                : const Icon(
                                    PhosphorIconsFill.userCircle,
                                    size: 32,
                                    color: ServioColorTokens.onPrimary,
                                  ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.name ?? 'Tamu Servio',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.h2.copyWith(
                                  color: ServioColorTokens.onPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isGuest
                                    ? 'Ketuk untuk masuk ke akun Servio Anda'
                                    : (user?.email ?? ''),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.caption.copyWith(
                                  color: ServioColorTokens.onPrimary.withValues(
                                    alpha: 0.88,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Wrap(
                                spacing: AppSpacing.xs,
                                runSpacing: AppSpacing.xs,
                                children: [
                                  StatusBadge(
                                    label: isGuest
                                        ? 'Mode Tamu'
                                        : (hasNik
                                              ? 'Akun Terverifikasi'
                                              : 'Lengkapi NIK'),
                                    tone: isGuest
                                        ? StatusBadgeTone.neutral
                                        : (hasNik
                                              ? StatusBadgeTone.success
                                              : StatusBadgeTone.warning),
                                    compact: true,
                                  ),
                                  if (!isGuest && user?.loyaltyTier != null)
                                    StatusBadge(
                                      label: '${user!.loyaltyTier} Member',
                                      tone: StatusBadgeTone.info,
                                      compact: true,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Icon(
                          PhosphorIconsRegular.caretRight,
                          size: 18,
                          color: ServioColorTokens.onPrimary.withValues(
                            alpha: 0.9,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderGradientActionIcon extends StatelessWidget {
  const _HeaderGradientActionIcon({
    this.buttonKey,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.badgeCount = 0,
  });

  final Key? buttonKey;
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          IconButton(
            key: buttonKey,
            tooltip: tooltip,
            onPressed: onTap,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Icon(
              icon,
              size: 22,
              color: ServioColorTokens.onPrimary,
            ),
          ),
          if (badgeCount > 0)
            Positioned(
              right: 6,
              top: 6,
              child: IgnorePointer(
                child: ServioCountBadge(count: badgeCount),
              ),
            ),
        ],
      ),
    );
  }
}

class _NikVerificationNudgeBanner extends StatelessWidget {
  const _NikVerificationNudgeBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      decoration: BoxDecoration(
        color: colors.warningSubtle,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.warning.withValues(alpha: 0.35)),
      ),
      padding: AppSpacing.cardPadding,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colors.warningSubtle,
              shape: BoxShape.circle,
              border: Border.all(color: colors.warning.withValues(alpha: 0.30)),
            ),
            alignment: Alignment.center,
            child: Icon(
              PhosphorIconsFill.identificationCard,
              size: 20,
              color: colors.warning,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Lengkapi Profil & NIK 16 Digit',
                  style: textTheme.bodyPrimary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Diperlukan untuk klaim garansi resmi & perlindungan escrow.',
                  style: textTheme.caption.copyWith(color: colors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          TextButton(
            onPressed: onTap,
            child: Text(
              'Lengkapi',
              style: textTheme.caption.copyWith(
                color: colors.primaryBright,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationsMenuCard extends StatelessWidget {
  const _NotificationsMenuCard({
    required this.unreadCount,
    required this.onTap,
  });

  final int unreadCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: EdgeInsets.zero,
      child: InkWell(
        key: const Key('profile_notifications_tile'),
        onTap: onTap,
        borderRadius: AppRadius.cardAll,
        child: Padding(
          padding: AppSpacing.cardPadding,
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: colors.errorSubtle,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colors.secondary.withValues(alpha: 0.25),
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  PhosphorIconsFill.bell,
                  size: 20,
                  color: colors.secondary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Notifikasi & Info Terkini',
                      style: textTheme.bodyPrimary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Update pesanan, promo & info escrow',
                      style: textTheme.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (unreadCount > 0) ...[
                const SizedBox(width: AppSpacing.sm),
                ServioCountBadge(count: unreadCount),
              ],
              const SizedBox(width: AppSpacing.xs),
              Icon(
                PhosphorIconsRegular.caretRight,
                size: 16,
                color: colors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuGroupGridSection extends StatelessWidget {
  const _MenuGroupGridSection({
    this.sectionKey,
    required this.title,
    required this.items,
  });

  final Key? sectionKey;
  final String title;
  final List<_AccountMenuItem> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      key: sectionKey,
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: textTheme.h3.copyWith(color: colors.textPrimary)),
          const SizedBox(height: AppSpacing.sm),
          for (var i = 0; i < items.length; i += 2) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _AccountGridTile(item: items[i])),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: i + 1 < items.length
                        ? _AccountGridTile(item: items[i + 1])
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AccountGridTile extends StatelessWidget {
  const _AccountGridTile({required this.item});

  final _AccountMenuItem item;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final palette = ServioDomainPalette.resolve(colors, item.domainKey);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: item.onTap,
        borderRadius: AppRadius.inputAll,
        child: Container(
          constraints: const BoxConstraints(minHeight: 92),
          decoration: BoxDecoration(
            color: colors.surfaceSubtle,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.border),
          ),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: palette.background,
                      borderRadius: AppRadius.inputAll,
                      border: Border.all(color: palette.border),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      item.icon,
                      size: 18,
                      color: palette.foreground,
                    ),
                  ),
                  if (item.badgeCount > 0)
                    ServioCountBadge(count: item.badgeCount)
                  else
                    Icon(
                      PhosphorIconsRegular.caretRight,
                      size: 14,
                      color: colors.textMuted,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.caption.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                item.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.microLabel.copyWith(color: colors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountMenuItem {
  const _AccountMenuItem({
    required this.icon,
    required this.domainKey,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String domainKey;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final int badgeCount;
}
