import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/widgets/theme_switcher_tile.dart';
import '../controllers/account_hub_controller.dart';
import '../widgets/customer_footer_trust_card.dart';
import '../widgets/shopee_orders_shortcut_card.dart';

/// Complete Shopee-style Tab 5 `Akun` Hub (`CUST-27`, `/account`).
class CustomerAccountHubTab extends StatelessWidget {
  const CustomerAccountHubTab({
    super.key,
    required this.session,
    required this.themeController,
    this.accountController,
    required this.onLogin,
    required this.onRegister,
    required this.onLogout,
    this.onOpenOrdersTab,
    this.unpaidCount = 1,
    this.processingCount = 1,
    this.activeDeliveryCount = 2,
    this.reviewCount = 1,
    this.warrantyCount = 2,
  });

  final AppSessionController session;
  final ThemeController themeController;
  final AccountHubController? accountController;
  final VoidCallback onLogin;
  final VoidCallback onRegister;
  final VoidCallback onLogout;
  final VoidCallback? onOpenOrdersTab;
  final int unpaidCount;
  final int processingCount;
  final int activeDeliveryCount;
  final int reviewCount;
  final int warrantyCount;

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

        return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.bottomNavClearance(context),
        ),
        children: [
          GlassContainer(
            tier: GlassTier.solid,
            borderRadius: AppRadius.cardAll,
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: colors.skyLight,
                      child: Icon(
                        PhosphorIconsFill.userCircle,
                        size: 32,
                        color: colors.primaryBright,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.name ?? 'Tamu Servio',
                            style: textTheme.h2.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user?.email ??
                                'Masuk untuk mengakses penuh fitur Servio',
                            style: textTheme.caption.copyWith(
                              color: colors.textSecondary,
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
                  ],
                ),
                if (!isGuest) ...[
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      _QuickIconChip(
                        icon: PhosphorIconsRegular.shieldCheck,
                        label: 'Keamanan',
                        onTap: () => _push(context, RouteNames.security),
                      ),
                      _QuickIconChip(
                        icon: PhosphorIconsRegular.shoppingCart,
                        label: 'Keranjang',
                        onTap: () => _push(context, RouteNames.cart),
                      ),
                      _QuickIconChip(
                        icon: PhosphorIconsRegular.chatCircleDots,
                        label: 'Obrolan',
                        onTap: () => _push(context, RouteNames.chat),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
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
                    style: textTheme.h3.copyWith(color: colors.textPrimary),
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
              onViewAll:
                  onOpenOrdersTab ??
                  () => _push(context, RouteNames.customerOrders),
              onWarrantyTap: () => _push(context, RouteNames.warranties),
            ),
            const SizedBox(height: AppSpacing.md),
            _MenuGroupSection(
              title: 'Dompet & Perlindungan',
              items: [
                _AccountMenuItem(
                  icon: PhosphorIconsRegular.wallet,
                  title: 'S-Pay Refund',
                  subtitle: 'Saldo refund & pencairan bank BI-FAST',
                  onTap: () => _push(context, RouteNames.spay),
                ),
                _AccountMenuItem(
                  icon: PhosphorIconsRegular.coins,
                  title: 'Servio Koin & Voucher',
                  subtitle: 'Klaim promo & cek tier loyalitas',
                  onTap: () => _push(context, RouteNames.loyalty),
                ),
                _AccountMenuItem(
                  icon: PhosphorIconsRegular.shieldCheck,
                  title: 'Pusat Garansi & Komplain',
                  subtitle: 'Ajukan klaim, retur & pantau SLA 72 jam',
                  onTap: () => _push(context, RouteNames.warranties),
                ),
                _AccountMenuItem(
                  icon: PhosphorIconsRegular.scales,
                  title: 'Pusat Mediasi & Sengketa',
                  subtitle: 'Diskusi 3 pihak & perlindungan dana escrow',
                  onTap: () =>
                      _push(context, RouteNames.complaintDetail('disp-901')),
                ),
                _AccountMenuItem(
                  icon: PhosphorIconsRegular.calendarCheck,
                  title: 'Perawatan Berkala',
                  subtitle:
                      accountController != null &&
                          accountController!.overdueMaintenanceCount > 0
                      ? '${accountController!.overdueMaintenanceCount} aset jatuh tempo servis'
                      : 'Pengingat jadwal servis rutin aset',
                  onTap: () => _push(context, RouteNames.maintenance),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _MenuGroupSection(
              title: 'Aktivitas & Pengaturan Akun',
              items: [
                _AccountMenuItem(
                  icon: PhosphorIconsRegular.bookBookmark,
                  title: 'Buku Logbook Servis',
                  subtitle: 'Riwayat perbaikan aset & ekspor logbook',
                  onTap: () => _push(context, RouteNames.history),
                ),
                _AccountMenuItem(
                  icon: PhosphorIconsRegular.heart,
                  title: 'Favorit',
                  subtitle: 'Layanan & produk tersimpan',
                  onTap: () => _push(context, RouteNames.favorites),
                ),
                _AccountMenuItem(
                  icon: PhosphorIconsRegular.sparkle,
                  title: 'Rekomendasi Cerdas',
                  subtitle: 'Saran perawatan hemat biaya',
                  onTap: () => _push(context, RouteNames.recommendations),
                ),
                _AccountMenuItem(
                  icon: PhosphorIconsRegular.userList,
                  title: 'Profil & Buku Alamat Saya',
                  subtitle: 'Identitas, NIK 16 digit & daftar alamat',
                  onTap: () => _push(context, RouteNames.customerProfile),
                ),
                _AccountMenuItem(
                  icon: PhosphorIconsRegular.lockKey,
                  title: 'Keamanan & Sesi Perangkat',
                  subtitle: 'Ubah kata sandi & kelola sesi aktif',
                  onTap: () => _push(context, RouteNames.security),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          _MenuGroupSection(
            title: 'Bantuan & Panduan SERVIO',
            items: [
              _AccountMenuItem(
                icon: PhosphorIconsRegular.lifebuoy,
                title: 'Pusat Bantuan 24/7',
                subtitle: 'Cari jawaban & hubungi tim dukungan',
                onTap: () => _push(context, RouteNames.support),
              ),
              _AccountMenuItem(
                icon: PhosphorIconsRegular.compass,
                title: 'Cara Kerja & SOP',
                subtitle: '4 langkah perlindungan konsumen Servio',
                onTap: () => _push(context, RouteNames.howItWorks),
              ),
              _AccountMenuItem(
                icon: PhosphorIconsRegular.question,
                title: 'FAQ & Perlindungan',
                subtitle: 'Tanya jawab garansi, escrow & sparepart',
                onTap: () => _push(context, RouteNames.faq),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ThemeSwitcherTile(controller: themeController),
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
    );
      },
    );
  }
}

class _QuickIconChip extends StatelessWidget {
  const _QuickIconChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.pillAll,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs + 2,
        ),
        decoration: BoxDecoration(
          color: colors.skyLight,
          borderRadius: AppRadius.pillAll,
          border: Border.all(color: colors.sky.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: colors.primaryBright),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: textTheme.microLabel.copyWith(color: colors.primaryBright),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuGroupSection extends StatelessWidget {
  const _MenuGroupSection({required this.title, required this.items});

  final String title;
  final List<_AccountMenuItem> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.xs,
            ),
            child: Text(
              title,
              style: textTheme.h3.copyWith(color: colors.textPrimary),
            ),
          ),
          for (var i = 0; i < items.length; i++) ...[
            ListTile(
              onTap: items[i].onTap,
              leading: Icon(items[i].icon, color: colors.primaryBright),
              title: Text(
                items[i].title,
                style: textTheme.bodyPrimary.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                items[i].subtitle,
                style: textTheme.caption.copyWith(color: colors.textMuted),
              ),
              trailing: Icon(
                PhosphorIconsRegular.caretRight,
                size: 16,
                color: colors.textMuted,
              ),
            ),
            if (i < items.length - 1)
              Divider(height: 1, color: colors.border),
          ],
        ],
      ),
    );
  }
}

class _AccountMenuItem {
  const _AccountMenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}
