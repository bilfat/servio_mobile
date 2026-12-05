import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../shared/layouts/worker_shell_scaffold.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/widgets/worker_top_header.dart';
import '../widgets/worker_phase1_dashboard_tab.dart';
import '../widgets/worker_phase1_profile_tab.dart';

/// Phase 1 4-tab Worker shell preview with [WorkerTopHeader] and [ThemeSwitcherTile].
class WorkerPhase1ShellScreen extends StatefulWidget {
  const WorkerPhase1ShellScreen({
    super.key,
    required this.session,
    this.themeController,
    this.initialTabIndex = 0,
  });

  final AppSessionController session;
  final ThemeController? themeController;
  final int initialTabIndex;

  @override
  State<WorkerPhase1ShellScreen> createState() =>
      _WorkerPhase1ShellScreenState();
}

class _WorkerPhase1ShellScreenState extends State<WorkerPhase1ShellScreen> {
  late int _currentIndex;
  bool _isOnline = true;
  ThemeController? _ownedThemeController;

  ThemeController get _themeController =>
      widget.themeController ?? (_ownedThemeController ??= ThemeController());

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTabIndex.clamp(0, 3);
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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.session,
      builder: (context, _) {
        final user = widget.session.currentUser;
        final body = switch (_currentIndex) {
          0 => WorkerPhase1DashboardTab(
            isOnline: _isOnline,
            onOpenJobsTab: () => setState(() => _currentIndex = 1),
          ),
          1 => const _WorkerTabPreview(
            badge: 'Workspace 05B & Garansi Rework',
            title: 'Daftar Pekerjaan Teknisi',
            description:
                '6 tab status (Tugas Masuk, Hari Ini, Terjadwal, Berlangsung, Selesai, Batal) & form eksekusi lapangan siap di Phase 6.',
            icon: PhosphorIconsFill.wrench,
          ),
          2 => const _WorkerTabPreview(
            badge: 'Inbox Pelanggan & Provider',
            title: 'Chat Teknisi',
            description:
                'Ruang percakapan realtime dengan Pelanggan dan Bengkel Naungan lengkap dengan kartu konteks tugas.',
            icon: PhosphorIconsFill.chatCircleText,
          ),
          _ => WorkerPhase1ProfileTab(
            session: widget.session,
            themeController: _themeController,
            onLogout: _logout,
          ),
        };

        return WorkerShellScaffold(
          currentIndex: _currentIndex,
          onTabTap: (index) => setState(() => _currentIndex = index),
          navItems: WorkerShellScaffold.defaultNavItems(
            jobsBadgeCount: 3,
            unreadChatCount: 1,
          ),
          topHeader: WorkerTopHeader(
            workerName: user?.name ?? 'Ahmad Teknisi',
            orgName: user?.organizationName ?? 'PT Servio Mandiri Teknik',
            employeeId: user?.employeeId ?? 'WRK-001',
            isOnline: _isOnline,
            notifCount: 2,
            onToggleOnline: () {
              setState(() => _isOnline = !_isOnline);
              FloatingToast.show(
                context,
                message: _isOnline
                    ? 'Status diubah ke Siap Bertugas.'
                    : 'Status diubah ke Istirahat.',
                type: ToastType.info,
              );
            },
            onNotifTap: () => FloatingToast.show(
              context,
              message: 'Notifikasi Worker hadir lengkap di Phase 6.',
              type: ToastType.info,
            ),
          ),
          body: body,
        );
      },
    );
  }
}

class _WorkerTabPreview extends StatelessWidget {
  const _WorkerTabPreview({
    required this.badge,
    required this.title,
    required this.description,
    required this.icon,
  });

  final String badge;
  final String title;
  final String description;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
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
                style: context.servioText.h1.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                description,
                style: context.servioText.bodySecondary.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
