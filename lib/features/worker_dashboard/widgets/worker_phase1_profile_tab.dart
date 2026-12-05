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

/// Phase 1 Worker Profil tab with verification status, [ThemeSwitcherTile], and logout.
class WorkerPhase1ProfileTab extends StatelessWidget {
  const WorkerPhase1ProfileTab({
    super.key,
    required this.session,
    required this.themeController,
    required this.onLogout,
  });

  final AppSessionController session;
  final ThemeController themeController;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final user = session.currentUser;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.bottomNavClearance(context),
      ),
      children: [
        GlassContainer(
          tier: GlassTier.solid,
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const StatusBadge(
                      label: 'Akun Terverifikasi',
                      icon: PhosphorIconsFill.sealCheck,
                      tone: StatusBadgeTone.success,
                    ),
                    StatusBadge(
                      label: user?.employeeId ?? 'WRK-001',
                      tone: StatusBadgeTone.primary,
                      compact: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                user?.name ?? 'Ahmad Teknisi',
                style: context.servioText.h2.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${user?.organizationName ?? 'PT Servio Mandiri Teknik'} · ${user?.email ?? ''}',
                style: context.servioText.bodySecondary.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ThemeSwitcherTile(controller: themeController),
        const SizedBox(height: AppSpacing.lg),
        GlassContainer(
          tier: GlassTier.solid,
          padding: AppSpacing.cardPadding,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              PhosphorIconsRegular.compass,
              color: colors.primaryBright,
            ),
            title: Text(
              'Kompetensi & Panduan SOP Teknisi',
              style: context.servioText.bodyPrimary.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              'Tree layanan dikuasai & aturan 14 tahap siklus servis.',
              style: context.servioText.caption.copyWith(
                color: colors.textSecondary,
              ),
            ),
            trailing: Icon(
              PhosphorIconsRegular.caretRight,
              color: colors.textMuted,
            ),
            onTap: () => FloatingToast.show(
              context,
              message: 'Detail kompetensi & SOP tersedia lengkap di Phase 6.',
              type: ToastType.info,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        ServioButton.outline(
          label: 'Keluar Akun',
          icon: PhosphorIconsRegular.signOut,
          onPressed: onLogout,
        ),
      ],
    );
  }
}
