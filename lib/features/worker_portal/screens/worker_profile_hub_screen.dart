import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_photo_preview_art.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/widgets/theme_switcher_tile.dart';
import '../controllers/worker_portal_controller.dart';
import '../widgets/worker_competency_tree_card.dart';
import '../widgets/worker_gps_telemetry_card.dart';

/// Complete Shopee-style Worker Profil Hub (`WORK-05`, `/worker/profile`).
class WorkerProfileHubScreen extends StatefulWidget {
  const WorkerProfileHubScreen({
    super.key,
    required this.session,
    required this.themeController,
    required this.onLogout,
    this.controller,
    this.onOpenGuide,
    this.onOpenJobsCompleted,
  });

  final AppSessionController session;
  final ThemeController themeController;
  final VoidCallback onLogout;
  final WorkerPortalController? controller;
  final VoidCallback? onOpenGuide;
  final VoidCallback? onOpenJobsCompleted;

  @override
  State<WorkerProfileHubScreen> createState() => _WorkerProfileHubScreenState();
}

class _WorkerProfileHubScreenState extends State<WorkerProfileHubScreen> {
  WorkerPortalController? _ownedController;

  WorkerPortalController get _controller =>
      widget.controller ?? (_ownedController ??= WorkerPortalController());

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  Future<void> _openPhotoSheet() async {
    final action = await ServioBottomSheet.show<String>(
      context,
      title: 'Foto Profil Teknisi',
      subtitle: 'Maks. 5 MB · Terlihat oleh pelanggan saat penugasan aktif',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ServioButton.primary(
            label: 'Pilih Foto Seragam Bengkel (Simulasi)',
            icon: PhosphorIconsRegular.camera,
            onPressed: () =>
                Navigator.of(context).pop('avatar_ahmad_seragam.jpg'),
          ),
          if (_controller.avatarLabel != null) ...[
            const SizedBox(height: AppSpacing.sm),
            ServioButton.outline(
              label: 'Hapus Foto Profil',
              icon: PhosphorIconsRegular.trash,
              onPressed: () => Navigator.of(context).pop('REMOVE'),
            ),
          ],
        ],
      ),
    );
    if (action == null || !mounted) return;
    if (action == 'REMOVE') {
      _controller.removeAvatar();
      FloatingToast.show(
        context,
        message: 'Foto profil dikembalikan ke inisial.',
        type: ToastType.info,
      );
    } else {
      _controller.updateAvatar(action);
      FloatingToast.show(
        context,
        message: 'Foto profil $action tersimpan.',
        type: ToastType.success,
      );
    }
  }

  Future<void> _openPasswordSheet() async {
    final changed = await ServioBottomSheet.show<bool>(
      context,
      title: 'Keamanan & Kata Sandi',
      subtitle: 'Ubah kata sandi akun teknisi Servio',
      child: const _WorkerPasswordForm(),
    );
    if (changed == true && mounted) {
      FloatingToast.show(
        context,
        message: 'Kata sandi akun teknisi berhasil diperbarui.',
        type: ToastType.success,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.session, _controller]),
      builder: (context, _) {
        final colors = context.servioColors;
        final textTheme = context.servioText;
        final user = widget.session.currentUser;
        final orgName = user?.organizationName ?? 'PT Servio Mandiri Teknik';
        final employeeId = user?.employeeId ?? 'WRK-001';
        final available = _controller.isAvailable;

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
              borderRadius: AppRadius.heroAll,
              padding: AppSpacing.heroPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      InkWell(
                        key: const Key('worker_avatar_button'),
                        onTap: _openPhotoSheet,
                        borderRadius: AppRadius.pillAll,
                        child: _controller.avatarLabel != null
                            ? ClipOval(
                                child: SizedBox(
                                  width: 56,
                                  height: 56,
                                  child: ServioPhotoPreviewArt(
                                    label: _controller.avatarLabel!,
                                    kind: ServioPhotoArtKind.pod,
                                    height: 56,
                                  ),
                                ),
                              )
                            : CircleAvatar(
                                radius: 28,
                                backgroundColor: colors.skyLight,
                                child: Icon(
                                  PhosphorIconsFill.wrench,
                                  size: 26,
                                  color: colors.primaryBright,
                                ),
                              ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.name ?? 'Ahmad Teknisi',
                              style: textTheme.h2.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                            Text(
                              'ID: $employeeId · $orgName',
                              style: textTheme.caption.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                            if (_controller.avatarLabel != null)
                              Text(
                                'Foto: ${_controller.avatarLabel}',
                                style: textTheme.microLabel.copyWith(
                                  color: colors.primaryBright,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      const StatusBadge(
                        label: 'Akun Terverifikasi',
                        icon: PhosphorIconsFill.sealCheck,
                        tone: StatusBadgeTone.success,
                        compact: true,
                      ),
                      const StatusBadge(
                        label: 'Teknisi Lapangan',
                        tone: StatusBadgeTone.primary,
                        compact: true,
                      ),
                      StatusBadge(
                        label:
                            '★ ${_controller.workerRatingScore.toStringAsFixed(1)} · ${_controller.completedMonthCount} Selesai',
                        tone: StatusBadgeTone.warning,
                        compact: true,
                      ),
                    ],
                  ),
                  Divider(height: AppSpacing.lg, color: colors.border),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: available,
                    onChanged: (_) {
                      _controller.toggleAvailability();
                      FloatingToast.show(
                        context,
                        message: _controller.isAvailable
                            ? 'Ketersediaan diubah: Tersedia (AVAILABLE).'
                            : 'Ketersediaan diubah: Tidak Tersedia (UNAVAILABLE).',
                        type: ToastType.info,
                      );
                    },
                    title: Text(
                      available
                          ? 'Ketersediaan: Tersedia (AVAILABLE)'
                          : 'Ketersediaan: Tidak Tersedia (UNAVAILABLE)',
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                    subtitle: Text(
                      'Menentukan apakah bengkel dapat menugaskan order baru',
                      style: textTheme.caption.copyWith(color: colors.textMuted),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: AppSpacing.sm,
              crossAxisSpacing: AppSpacing.sm,
              childAspectRatio: 1.45,
              children: [
                _MetricMiniCard(
                  title: 'Bengkel Induk',
                  value: orgName,
                ),
                _MetricMiniCard(
                  title: 'Jadwal Kerja Bengkel',
                  value: _controller.workshopScheduleLabel,
                ),
                _MetricMiniCard(
                  title: 'Kontak WA & Email',
                  value:
                      '${user?.phone ?? '+62 812-8800-4455'}\n${user?.email ?? 'ahmad.teknisi@servio.id'}',
                ),
                _MetricMiniCard(
                  title: 'Kehadiran Hari Ini',
                  value: available ? 'Hadir & Siap Tugas' : 'Tidak Tersedia (OFF)',
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            WorkerCompetencyTreeCard(competencies: _controller.competencies),
            const SizedBox(height: AppSpacing.md),
            WorkerGpsTelemetryCard(
              telemetry: _controller.gpsTelemetry,
              onSelectPermissionState: (code) {
                _controller.setGpsTrackingStatus(code);
                FloatingToast.show(
                  context,
                  message: 'Status GPS diperbarui ke $code.',
                  type: ToastType.info,
                );
              },
              onToggleTracking: () {
                _controller.toggleGpsTracking();
                FloatingToast.show(
                  context,
                  message: _controller.gpsTelemetry.isActive
                      ? 'Pelacakan GPS diaktifkan.'
                      : 'Pelacakan GPS dihentikan.',
                  type: ToastType.info,
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),
            GlassContainer(
              tier: GlassTier.solid,
              borderRadius: AppRadius.cardAll,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Column(
                children: [
                  ListTile(
                    onTap: widget.onOpenGuide ??
                        () => Navigator.of(context).pushNamed(
                          RouteNames.workerGuide,
                        ),
                    leading: Icon(
                      PhosphorIconsFill.bookOpenText,
                      color: colors.primaryBright,
                    ),
                    title: Text(
                      'Buku Saku Panduan SOP & Batasan Wewenang',
                      style: textTheme.bodyPrimary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      '8 Langkah Eksekusi, 10 Hak vs 10 Larangan, Escrow',
                      style: textTheme.caption.copyWith(color: colors.textMuted),
                    ),
                    trailing: Icon(
                      PhosphorIconsRegular.caretRight,
                      color: colors.textMuted,
                    ),
                  ),
                  Divider(height: 1, color: colors.border),
                  ListTile(
                    onTap: widget.onOpenJobsCompleted ??
                        () => FloatingToast.show(
                          context,
                          message:
                              '${_controller.completedMonthCount} tugas tuntas bulan ini.',
                          type: ToastType.info,
                        ),
                    leading: Icon(
                      PhosphorIconsRegular.chartBar,
                      color: colors.primaryBright,
                    ),
                    title: Text(
                      'Riwayat Tugas & Performa',
                      style: textTheme.bodyPrimary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      '${_controller.fullRepairCompletedCount} Servis · ${_controller.diagnosisOnlyCompletedCount} Diagnosa',
                      style: textTheme.caption.copyWith(color: colors.textMuted),
                    ),
                    trailing: Icon(
                      PhosphorIconsRegular.caretRight,
                      color: colors.textMuted,
                    ),
                  ),
                  Divider(height: 1, color: colors.border),
                  ListTile(
                    onTap: _openPasswordSheet,
                    leading: Icon(
                      PhosphorIconsRegular.lockKey,
                      color: colors.primaryBright,
                    ),
                    title: Text(
                      'Ubah Kata Sandi / Keamanan',
                      style: textTheme.bodyPrimary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: Icon(
                      PhosphorIconsRegular.caretRight,
                      color: colors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ThemeSwitcherTile(controller: widget.themeController),
            const SizedBox(height: AppSpacing.lg),
            ServioButton.outline(
              label: 'Keluar Akun',
              icon: PhosphorIconsRegular.signOut,
              onPressed: widget.onLogout,
            ),
          ],
        );
      },
    );
  }
}

class _MetricMiniCard extends StatelessWidget {
  const _MetricMiniCard({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.microLabel.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.caption.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkerPasswordForm extends StatefulWidget {
  const _WorkerPasswordForm();

  @override
  State<_WorkerPasswordForm> createState() => _WorkerPasswordFormState();
}

class _WorkerPasswordFormState extends State<_WorkerPasswordForm> {
  final TextEditingController _oldCtrl = TextEditingController();
  final TextEditingController _newCtrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _oldCtrl.dispose();
    _newCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (_oldCtrl.text.trim().isEmpty || _newCtrl.text.trim().length < 6) {
      setState(() => _error = 'Kata sandi baru minimal 6 karakter.');
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _oldCtrl,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Kata Sandi Saat Ini'),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _newCtrl,
          obscureText: true,
          decoration: InputDecoration(
            labelText: 'Kata Sandi Baru (Min. 6 karakter)',
            errorText: _error,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ServioButton.workerHighContrast(
          label: 'Simpan Kata Sandi Baru',
          onPressed: _submit,
        ),
      ],
    );
  }
}

