import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';

/// Dedicated Customer Settings screen (`/settings`) hosting Dark Mode switch, KYC, Security, & Logout.
class CustomerSettingsScreen extends StatefulWidget {
  const CustomerSettingsScreen({
    super.key,
    required this.session,
    required this.themeController,
    required this.onLogout,
    this.onNavigateRoute,
  });

  final AppSessionController session;
  final ThemeController themeController;
  final VoidCallback onLogout;
  final ValueChanged<String>? onNavigateRoute;

  @override
  State<CustomerSettingsScreen> createState() => _CustomerSettingsScreenState();
}

class _CustomerSettingsScreenState extends State<CustomerSettingsScreen> {
  bool _biometricEnabled = false;

  void _navigate(String route) {
    if (widget.onNavigateRoute != null) {
      widget.onNavigateRoute!(route);
      return;
    }
    Navigator.of(context).pushNamed(route);
  }

  void _toggleBiometric(bool enabled) {
    AppMotion.selectionHaptic();
    setState(() => _biometricEnabled = enabled);
    FloatingToast.show(
      context,
      message: enabled
          ? 'Login biometrik / sidik jari diaktifkan.'
          : 'Login biometrik dinonaktifkan.',
      type: ToastType.info,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FocusedPageScaffold(
      title: 'Pengaturan',
      subtitle: 'Akun, tampilan, & keamanan',
      body: ListenableBuilder(
        listenable: Listenable.merge([widget.session, widget.themeController]),
        builder: (context, _) {
          final colors = context.servioColors;
          final user = widget.session.currentUser;
          final isGuest = widget.session.isGuest;
          final hasNik = user?.nik != null && user!.nik!.trim().isNotEmpty;
          final isDark = widget.themeController.isDark;

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              _SettingsSectionCard(
                title: 'Akun & Verifikasi',
                rows: [
                  _SettingsNavRow(
                    icon: PhosphorIconsRegular.userCircle,
                    iconColor: colors.primaryBright,
                    iconBackground: colors.skyLight,
                    title: 'Ubah Profil',
                    subtitle: 'Nama tampilan, foto profil, bio & kontak',
                    onTap: () => _navigate(RouteNames.customerProfile),
                  ),
                  _SettingsNavRow(
                    icon: PhosphorIconsRegular.identificationCard,
                    iconColor: hasNik ? colors.success : colors.warning,
                    iconBackground: hasNik
                        ? colors.successSubtle
                        : colors.warningSubtle,
                    title: 'Lengkapi NIK / KYC',
                    subtitle: hasNik
                        ? 'e-KTP 16 digit telah terverifikasi permanen'
                        : 'Verifikasi NIK 16 digit untuk klaim garansi',
                    onTap: () => _navigate(RouteNames.customerProfile),
                  ),
                  _SettingsNavRow(
                    icon: PhosphorIconsRegular.mapPin,
                    iconColor: colors.info,
                    iconBackground: colors.infoSubtle,
                    title: 'Buku Alamat',
                    subtitle: 'Kelola alamat servis & titik pengiriman',
                    onTap: () => _navigate(RouteNames.profileAddresses),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _SettingsSectionCard(
                title: 'Tampilan & Preferensi',
                rows: [
                  _SettingsSwitchRow(
                    switchKey: const Key('settings_dark_mode_switch'),
                    icon: isDark
                        ? PhosphorIconsFill.moonStars
                        : PhosphorIconsRegular.sun,
                    iconColor: colors.primaryBright,
                    iconBackground: colors.skyLight,
                    title: 'Mode Gelap',
                    subtitle: isDark
                        ? 'Tema Deep Navy aktif'
                        : 'Tema terang bersih aktif',
                    value: isDark,
                    onChanged: (v) {
                      AppMotion.selectionHaptic();
                      widget.themeController.setThemeMode(
                        v ? ThemeMode.dark : ThemeMode.light,
                      );
                    },
                  ),
                  _SettingsNavRow(
                    icon: PhosphorIconsRegular.bell,
                    iconColor: colors.secondary,
                    iconBackground: colors.errorSubtle,
                    title: 'Notifikasi & Info',
                    subtitle: 'Update pesanan, garansi, S-Pay & promo',
                    onTap: () => _navigate(RouteNames.notifications),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _SettingsSectionCard(
                title: 'Keamanan',
                rows: [
                  _SettingsSwitchRow(
                    switchKey: const Key('settings_biometric_switch'),
                    icon: PhosphorIconsRegular.fingerprint,
                    iconColor: colors.success,
                    iconBackground: colors.successSubtle,
                    title: 'Biometrik / Sidik Jari',
                    subtitle: 'Verifikasi cepat saat masuk & transaksi',
                    value: _biometricEnabled,
                    onChanged: _toggleBiometric,
                  ),
                  _SettingsNavRow(
                    icon: PhosphorIconsRegular.lockKey,
                    iconColor: colors.primaryBright,
                    iconBackground: colors.skyLight,
                    title: 'Kata Sandi & Sesi Perangkat',
                    subtitle: 'Ubah sandi akun & kelola perangkat aktif',
                    onTap: () => _navigate(RouteNames.security),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _SettingsSectionCard(
                title: 'Pembayaran & Bantuan',
                rows: [
                  _SettingsNavRow(
                    icon: PhosphorIconsRegular.wallet,
                    iconColor: colors.info,
                    iconBackground: colors.infoSubtle,
                    title: 'Rekening Bank S-Pay',
                    subtitle: 'Saldo refund escrow & pencairan BI-FAST',
                    onTap: () => _navigate(RouteNames.spay),
                  ),
                  _SettingsNavRow(
                    icon: PhosphorIconsRegular.lifebuoy,
                    iconColor: colors.warning,
                    iconBackground: colors.warningSubtle,
                    title: 'Pusat Bantuan 24/7',
                    subtitle: 'FAQ, SOP layanan & hubungi tim Servio',
                    onTap: () => _navigate(RouteNames.support),
                  ),
                ],
              ),
              if (!isGuest) ...[
                const SizedBox(height: AppSpacing.lg),
                ServioButton.outline(
                  key: const Key('settings_logout_btn'),
                  label: 'Keluar Akun',
                  icon: PhosphorIconsRegular.signOut,
                  onPressed: widget.onLogout,
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _SettingsSectionCard extends StatelessWidget {
  const _SettingsSectionCard({required this.title, required this.rows});

  final String title;
  final List<Widget> rows;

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
          for (var i = 0; i < rows.length; i++) ...[
            rows[i],
            if (i < rows.length - 1) Divider(height: 1, color: colors.border),
          ],
        ],
      ),
    );
  }
}

class _SettingsLeadingWell extends StatelessWidget {
  const _SettingsLeadingWell({
    required this.icon,
    required this.color,
    required this.background,
  });

  final IconData icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 20, color: color),
    );
  }
}

class _SettingsNavRow extends StatelessWidget {
  const _SettingsNavRow({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            _SettingsLeadingWell(
              icon: icon,
              color: iconColor,
              background: iconBackground,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.bodyPrimary.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: textTheme.caption.copyWith(color: colors.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(
              PhosphorIconsRegular.caretRight,
              size: 16,
              color: colors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsSwitchRow extends StatelessWidget {
  const _SettingsSwitchRow({
    required this.switchKey,
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final Key switchKey;
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            _SettingsLeadingWell(
              icon: icon,
              color: iconColor,
              background: iconBackground,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.bodyPrimary.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: textTheme.caption.copyWith(color: colors.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Switch.adaptive(
              key: switchKey,
              value: value,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}
