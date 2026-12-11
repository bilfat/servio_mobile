import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/network/api_config.dart';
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
import '../widgets/worker_gps_telemetry_card.dart';
import '../widgets/worker_photo_gallery_field.dart';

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

  bool _isUploadingAvatar = false;

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  Future<void> _openPhotoSheet() async {
    final user = widget.session.currentUser;
    final hasAnyPhoto =
        (user?.avatarUrl?.trim().isNotEmpty ?? false) ||
        (_controller.avatarLabel?.trim().isNotEmpty ?? false) ||
        (user?.avatarLabel?.trim().isNotEmpty ?? false);

    final action = await ServioBottomSheet.show<String>(
      context,
      title: 'Foto Profil Teknisi',
      subtitle: 'Maks. 5 MB · Terlihat oleh pelanggan saat penugasan aktif',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ServioButton.primary(
            key: const Key('worker_avatar_camera_btn'),
            label: 'Ambil Foto Kamera',
            icon: PhosphorIconsRegular.camera,
            onPressed: () => Navigator.of(context).pop('CAMERA'),
          ),
          const SizedBox(height: AppSpacing.sm),
          ServioButton.outline(
            key: const Key('worker_avatar_gallery_btn'),
            label: 'Pilih dari Galeri',
            icon: PhosphorIconsRegular.images,
            onPressed: () => Navigator.of(context).pop('GALLERY'),
          ),
          if (hasAnyPhoto) ...[
            const SizedBox(height: AppSpacing.sm),
            ServioButton.outline(
              key: const Key('worker_avatar_remove_btn'),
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
      setState(() => _isUploadingAvatar = true);
      final res = await widget.session.updateProfile(
        displayName: user?.name ?? 'Ahmad Teknisi',
        clearAvatar: true,
        clearAvatarLabel: true,
      );
      _controller.removeAvatar();
      if (!mounted) return;
      setState(() => _isUploadingAvatar = false);
      FloatingToast.show(
        context,
        message: res.isSuccess
            ? 'Foto profil dikembalikan ke inisial.'
            : (res.message ?? 'Gagal menghapus foto profil.'),
        type: res.isSuccess ? ToastType.info : ToastType.error,
      );
      return;
    }

    final source =
        action == 'CAMERA' ? ImageSource.camera : ImageSource.gallery;
    final picked = await WorkerPhotoGalleryField.pickImageBytes(source);
    if (!mounted) return;
    if (!picked.unsupported && (picked.bytes == null || picked.name == null)) {
      return;
    }

    final uploadBytes = picked.unsupported
        ? const <int>[1, 2, 3, 4]
        : picked.bytes!;
    final uploadName = picked.unsupported
        ? 'avatar_ahmad_seragam.jpg'
        : picked.name!;

    setState(() => _isUploadingAvatar = true);
    final res = await widget.session.uploadProfileAvatar(
      bytes: uploadBytes,
      filename: uploadName,
      avatarLabel: uploadName,
    );
    if (!mounted) return;
    setState(() => _isUploadingAvatar = false);
    if (res.isSuccess) {
      _controller.updateAvatar(uploadName);
    }
    FloatingToast.show(
      context,
      message: res.isSuccess
          ? 'Foto profil berhasil diperbarui.'
          : (res.message ?? 'Gagal mengunggah foto profil.'),
      type: res.isSuccess ? ToastType.success : ToastType.error,
    );
  }

  Future<void> _openPasswordSheet() async {
    final changed = await ServioBottomSheet.show<bool>(
      context,
      title: 'Keamanan & Kata Sandi',
      subtitle: 'Ubah kata sandi akun teknisi Servio',
      child: _WorkerPasswordForm(session: widget.session),
    );
    if (changed == true && mounted) {
      FloatingToast.show(
        context,
        message: 'Kata sandi akun teknisi berhasil diperbarui.',
        type: ToastType.success,
      );
    }
  }

  Widget _buildProfileAvatar(
    BuildContext context, {
    required String? avatarUrl,
    required String? avatarLabel,
  }) {
    final colors = context.servioColors;
    final labelFallback = (avatarLabel != null && avatarLabel.trim().isNotEmpty)
        ? ClipOval(
            child: SizedBox(
              width: 56,
              height: 56,
              child: ServioPhotoPreviewArt(
                label: avatarLabel,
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
          );

    final resolvedUrl = ApiConfig.resolveMediaUrl(
      avatarUrl,
      baseUrl: ApiConfig.identityBaseUrl,
    );
    final hasRemoteAvatar =
        resolvedUrl != null &&
        (resolvedUrl.startsWith('http://') ||
            resolvedUrl.startsWith('https://') ||
            resolvedUrl.startsWith('/'));

    if (!hasRemoteAvatar) return labelFallback;

    return ClipOval(
      child: SizedBox(
        width: 56,
        height: 56,
        child: Image.network(
          resolvedUrl,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => labelFallback,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.session, _controller]),
      builder: (context, _) {
        final colors = context.servioColors;
        final textTheme = context.servioText;
        final user = widget.session.currentUser;
        final orgName =
            _controller.providerOrganizationName ??
            user?.organizationName ??
            'PT Servio Mandiri Teknik';
        final employeeId = user?.employeeId ?? 'WRK-001';
        final available = _controller.isAvailable;
        final avatarLabel = _controller.avatarLabel ?? user?.avatarLabel;
        final checkInOverview = _controller.checkInOverview;
        final checkInSummary = checkInOverview?.summary;
        final checkInStatusSummary = _controller.isCheckedIn
            ? (_controller.lastCheckInLabel ?? 'Sudah Check-In')
            : 'Belum Check-In Hari Ini';
        final punctualityLine = checkInSummary != null
            ? '${checkInSummary.onTimeCount}/${checkInSummary.totalDays} Tepat Waktu (${checkInSummary.punctualityRatePercent}%)'
            : (_controller.isCheckedIn ? 'Hadir Hari Ini' : 'Ketuk Dashboard untuk Check-In');

        return ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xxl,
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
                        onTap: _isUploadingAvatar ? null : _openPhotoSheet,
                        borderRadius: AppRadius.pillAll,
                        child: _isUploadingAvatar
                            ? const SizedBox(
                                width: 56,
                                height: 56,
                                child: Center(
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                            : _buildProfileAvatar(
                                context,
                                avatarUrl: user?.avatarUrl,
                                avatarLabel: avatarLabel,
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
                              'Naungan: $orgName',
                              key: const Key('worker_profile_org_name'),
                              style: textTheme.caption.copyWith(
                                color: colors.primaryBright,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'ID: $employeeId',
                              style: textTheme.microLabel.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                            if (avatarLabel != null &&
                                avatarLabel.trim().isNotEmpty)
                              Text(
                                'Foto: $avatarLabel',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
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
                    key: const Key('worker_profile_availability_switch'),
                    contentPadding: EdgeInsets.zero,
                    value: available,
                    onChanged: (_) {
                      unawaited(() async {
                        final ok = await _controller.toggleAvailabilityAsync();
                        if (!context.mounted) return;
                        if (!ok) {
                          FloatingToast.show(
                            context,
                            message:
                                _controller.actionErrorMessage ??
                                'Gagal memperbarui status kesiapan.',
                            type: ToastType.error,
                          );
                          return;
                        }
                        FloatingToast.show(
                          context,
                          message: _controller.isAvailable
                              ? 'Status kerja diubah ke Siap Bertugas.'
                              : 'Status kerja diubah ke Istirahat.',
                          type: ToastType.info,
                        );
                      }());
                    },
                    title: Text(
                      available
                          ? 'Status Kerja: Siap Bertugas'
                          : 'Status Kerja: Istirahat',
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
                  title: 'Provider Naungan',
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
                  title: 'Absensi Check-In Shift',
                  value: '$checkInStatusSummary\n$punctualityLine',
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            WorkerGpsTelemetryCard(
              telemetry: _controller.gpsTelemetry,
              onToggleTracking: () {
                unawaited(() async {
                  final ok = await _controller.toggleGpsTrackingAsync();
                  if (!context.mounted) return;
                  if (!ok) {
                    FloatingToast.show(
                      context,
                      message:
                          _controller.actionErrorMessage ??
                          'Lokasi GPS tidak tersedia.',
                      type: ToastType.error,
                    );
                    return;
                  }
                  FloatingToast.show(
                    context,
                    message: _controller.gpsTelemetry.isActive
                        ? 'Pelacakan GPS diaktifkan.'
                        : 'Pelacakan GPS dihentikan.',
                    type: ToastType.info,
                  );
                }());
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
                      '8 Langkah Pengerjaan, Batasan Wewenang & Garansi',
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
  const _WorkerPasswordForm({required this.session});

  final AppSessionController session;

  @override
  State<_WorkerPasswordForm> createState() => _WorkerPasswordFormState();
}

class _WorkerPasswordFormState extends State<_WorkerPasswordForm> {
  final TextEditingController _oldCtrl = TextEditingController();
  final TextEditingController _newCtrl = TextEditingController();
  String? _error;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _oldCtrl.dispose();
    _newCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final oldPass = _oldCtrl.text.trim();
    final newPass = _newCtrl.text.trim();
    if (oldPass.isEmpty) {
      setState(() => _error = 'Kata sandi saat ini wajib diisi.');
      return;
    }
    if (newPass.length < 6) {
      setState(() => _error = 'Kata sandi baru minimal 6 karakter.');
      return;
    }
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    final res = await widget.session.changePassword(
      oldPassword: oldPass,
      newPassword: newPass,
    );
    if (!mounted) return;
    if (!res.isSuccess) {
      setState(() {
        _isSubmitting = false;
        _error = res.message;
      });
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
          key: const Key('worker_old_password_field'),
          controller: _oldCtrl,
          obscureText: true,
          enabled: !_isSubmitting,
          decoration: const InputDecoration(labelText: 'Kata Sandi Saat Ini'),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          key: const Key('worker_new_password_field'),
          controller: _newCtrl,
          obscureText: true,
          enabled: !_isSubmitting,
          decoration: InputDecoration(
            labelText: 'Kata Sandi Baru (Min. 6 karakter)',
            errorText: _error,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ServioButton.workerHighContrast(
          key: const Key('worker_save_password_btn'),
          label: _isSubmitting ? 'Menyimpan...' : 'Simpan Kata Sandi Baru',
          onPressed: _isSubmitting ? null : () => unawaited(_submit()),
        ),
      ],
    );
  }
}

