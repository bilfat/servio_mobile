import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/state/app_session_controller.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/widgets/theme_switcher_tile.dart';

/// Phase 1 Shopee-style Account Hub preview with live [ThemeSwitcherTile] and auth actions.
class CustomerPhase1AccountTab extends StatelessWidget {
  const CustomerPhase1AccountTab({
    super.key,
    required this.session,
    required this.themeController,
    required this.onLogin,
    required this.onRegister,
    required this.onLogout,
  });

  final AppSessionController session;
  final ThemeController themeController;
  final VoidCallback onLogin;
  final VoidCallback onRegister;
  final VoidCallback onLogout;

  static const _hubShortcuts = <(IconData, String, String)>[
    (PhosphorIconsRegular.receipt, 'Pesanan Saya', 'Lacak jasa & pengiriman barang'),
    (PhosphorIconsRegular.wallet, 'Dompet Refund S-Pay', 'Saldo refund & pencairan bank'),
    (PhosphorIconsRegular.shieldCheck, 'Garansi & Mediasi', 'Klaim perbaikan ulang & retur'),
    (PhosphorIconsRegular.wrench, 'Perawatan Berkala', 'Jadwal servis rutin aset Anda'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final user = session.currentUser;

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
            padding: AppSpacing.cardPadding,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: colors.sky,
                  child: Icon(
                    PhosphorIconsFill.userCircle,
                    size: 30,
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
                        style: context.servioText.h2.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        user?.email ?? 'Masuk untuk mengakses penuh fitur Servio',
                        style: context.servioText.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.xs,
                        children: [
                          StatusBadge(
                            label: session.isGuest
                                ? 'Mode Tamu'
                                : 'Akun Terverifikasi',
                            tone: session.isGuest
                                ? StatusBadgeTone.neutral
                                : StatusBadgeTone.success,
                            compact: true,
                          ),
                          if (user?.loyaltyTier != null)
                            StatusBadge(
                              label: 'Tier ${user!.loyaltyTier}',
                              tone: StatusBadgeTone.warning,
                              compact: true,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (session.isGuest) ...[
            const SizedBox(height: AppSpacing.md),
            ServioButton.primary(
              label: 'Masuk ke Akun',
              useBrandGradient: true,
              onPressed: onLogin,
            ),
            const SizedBox(height: AppSpacing.sm),
            ServioButton.outline(
              label: 'Daftar Pelanggan Baru',
              onPressed: onRegister,
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          ThemeSwitcherTile(controller: themeController),
          const SizedBox(height: AppSpacing.lg),
          GlassContainer(
            tier: GlassTier.solid,
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pusat Personal Akun',
                  style: context.servioText.h3.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                for (int i = 0; i < _hubShortcuts.length; i++) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      _hubShortcuts[i].$1,
                      color: colors.primaryBright,
                    ),
                    title: Text(
                      _hubShortcuts[i].$2,
                      style: context.servioText.bodyPrimary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      _hubShortcuts[i].$3,
                      style: context.servioText.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    trailing: Icon(
                      PhosphorIconsRegular.caretRight,
                      size: 16,
                      color: colors.textMuted,
                    ),
                    onTap: () => FloatingToast.show(
                      context,
                      message:
                          'Menu "${_hubShortcuts[i].$2}" siap dibuka pada Phase 3–5.',
                      type: ToastType.info,
                    ),
                  ),
                  if (i < _hubShortcuts.length - 1)
                    Divider(height: 1, color: colors.border),
                ],
              ],
            ),
          ),
          if (!session.isGuest) ...[
            const SizedBox(height: AppSpacing.xl),
            ServioButton.outline(
              label: 'Keluar Akun',
              icon: PhosphorIconsRegular.signOut,
              onPressed: onLogout,
            ),
          ],
        ],
      ),
    );
  }
}
