import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/network/api_config.dart';
import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/state/location_controller.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_photo_preview_art.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../auth/models/app_user.dart';
import '../../location/services/emsifa_region_service.dart';
import '../widgets/address_book_section.dart';
import '../widgets/complete_nik_sheet.dart';
import '../widgets/edit_profile_sheet.dart';

/// Shopee-style `Ubah Profil` screen (`/profile`) with centered avatar, grouped inline rows & Address Book.
class ProfileDetailScreen extends StatefulWidget {
  const ProfileDetailScreen({
    super.key,
    required this.session,
    this.locationController,
    this.regionService,
  });

  final AppSessionController session;
  final LocationController? locationController;
  final EmsifaRegionService? regionService;

  @override
  State<ProfileDetailScreen> createState() => _ProfileDetailScreenState();
}

class _ProfileDetailScreenState extends State<ProfileDetailScreen> {
  static const List<int> _sampleAvatarPngBytes = <int>[
    0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a,
    0x00, 0x00, 0x00, 0x0d, 0x49, 0x48, 0x44, 0x52,
    0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1f, 0x15, 0xc4,
    0x89, 0x00, 0x00, 0x00, 0x0d, 0x49, 0x44, 0x41,
    0x54, 0x78, 0x9c, 0x63, 0x50, 0x4d, 0x7e, 0xfd,
    0x1f, 0x00, 0x04, 0x97, 0x02, 0x73, 0x56, 0xdd,
    0xaf, 0x7c, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45,
    0x4e, 0x44, 0xae, 0x42, 0x60, 0x82,
  ];

  LocationController? _ownedLocation;

  LocationController get _location =>
      widget.locationController ?? (_ownedLocation ??= LocationController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.session.isAuthenticated) {
        widget.session.refreshProfile();
      }
      _location.syncAddressesFromBackend();
    });
  }

  @override
  void dispose() {
    _ownedLocation?.dispose();
    super.dispose();
  }

  Future<void> _openCompleteNikSheet() {
    return ServioBottomSheet.show<void>(
      context,
      title: 'Lengkapi NIK (16 Digit)',
      subtitle: 'Bersifat permanen untuk verifikasi klaim & perlindungan transaksi',
      child: CompleteNikSheet(session: widget.session),
    );
  }

  Future<void> _openEditProfileSheet() {
    return EditProfileSheet.show(context, session: widget.session);
  }

  Future<void> _openAvatarPickerSheet(AppUser? user) async {
    final currentName = user?.name ?? 'Pelanggan Servio';
    const presets = ['Foto Studio A', 'Potret Rumah', 'Avatar Biru'];
    await ServioBottomSheet.show<void>(
      context,
      title: 'Foto Profil Pelanggan',
      subtitle: 'Pilih avatar atau unggah foto profil akun Anda',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final label in presets) ...[
            ServioButton.outline(
              label: label,
              icon: PhosphorIconsRegular.userCircle,
              onPressed: () async {
                final res = widget.session.isLiveAuth
                    ? await widget.session.uploadProfileAvatar(
                        bytes: _sampleAvatarPngBytes,
                        filename:
                            '${label.toLowerCase().replaceAll(' ', '_')}.png',
                        avatarLabel: label,
                      )
                    : await widget.session.updateProfile(
                        displayName: currentName,
                        avatarLabel: label,
                      );
                if (!mounted) return;
                if (!res.isSuccess) {
                  FloatingToast.show(
                    context,
                    message: res.message ?? 'Gagal memperbarui foto profil.',
                    type: ToastType.error,
                  );
                  return;
                }
                Navigator.of(context).pop();
                FloatingToast.show(
                  context,
                  message: 'Foto profil "$label" diterapkan.',
                  type: ToastType.success,
                );
              },
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          if (user?.avatarLabel != null)
            ServioButton.outline(
              key: const ValueKey('profile_remove_avatar_btn'),
              label: 'Hapus Foto Profil',
              icon: PhosphorIconsRegular.trash,
              onPressed: () async {
                await widget.session.updateProfile(
                  displayName: currentName,
                  clearAvatarLabel: true,
                );
                if (!mounted) return;
                Navigator.of(context).pop();
                FloatingToast.show(
                  context,
                  message: 'Foto profil dihapus ke inisial default.',
                  type: ToastType.info,
                );
              },
            ),
        ],
      ),
    );
  }

  String? _resolveAvatarUrl(String? rawUrl) {
    final clean = rawUrl?.trim();
    if (clean == null || clean.isEmpty || clean == '/brand/logo.png') {
      return null;
    }
    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      return clean;
    }
    return Uri.parse(ApiConfig.identityBaseUrl).resolve(clean).toString();
  }

  Widget _buildFallbackAvatar(
    BuildContext context,
    AppUser? user,
  ) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    if (user?.avatarLabel != null) {
      return Text(
        user!.avatarLabel!
            .substring(0, user.avatarLabel!.length >= 2 ? 2 : 1)
            .toUpperCase(),
        style: textTheme.h2.copyWith(color: colors.primaryBright),
      );
    }
    return Icon(
      PhosphorIconsFill.userCircle,
      size: 40,
      color: colors.primaryBright,
    );
  }

  void _openKtpPreviewDialog(AppUser? user, String? nik) {
    final colors = context.servioColors;
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: colors.surfaceElevated,
        title: const Text('Dokumen Resmi e-KTP'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ServioPhotoPreviewArt(
              label: user?.ktpFileLabel ?? 'e-KTP_${user?.id ?? 'CUST'}.jpg',
              kind: ServioPhotoArtKind.after,
              height: 150,
              showFooterLabel: true,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'NIK: ${nik?.trim().isNotEmpty == true ? nik : 'Belum Dilengkapi'}',
              style: context.servioText.caption.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          ServioButton.primary(
            label: 'Tutup',
            onPressed: () => Navigator.of(dialogCtx).pop(),
          ),
        ],
      ),
    );
  }

  String _formatGender(String? raw) {
    return switch (raw?.toUpperCase()) {
      'LAKI_LAKI' => 'Laki-laki',
      'LAINNYA' => 'Lainnya',
      _ => 'Perempuan',
    };
  }

  @override
  Widget build(BuildContext context) {
    return FocusedPageScaffold(
      title: 'Ubah Profil',
      subtitle: 'Identitas akun, verifikasi NIK & buku alamat',
      body: ListenableBuilder(
        listenable: Listenable.merge([widget.session, _location]),
        builder: (context, _) {
          final colors = context.servioColors;
          final textTheme = context.servioText;
          final user = widget.session.currentUser;
          final nik = user?.nik;
          final hasNik = nik != null && nik.trim().isNotEmpty;

          final profileRows = [
            (
              key: const Key('profile_row_nama'),
              label: 'Nama',
              value: user?.name ?? 'Pelanggan Servio',
              isMuted: false,
              valueColor: null,
              onTap: _openEditProfileSheet,
            ),
            (
              key: const Key('profile_row_bio'),
              label: 'Bio',
              value: (user?.bio != null && user!.bio!.isNotEmpty)
                  ? user.bio!
                  : 'Atur Sekarang',
              isMuted: user?.bio == null || user!.bio!.isEmpty,
              valueColor: null,
              onTap: _openEditProfileSheet,
            ),
            (
              key: const Key('profile_row_gender'),
              label: 'Jenis Kelamin',
              value: _formatGender(user?.gender),
              isMuted: false,
              valueColor: null,
              onTap: _openEditProfileSheet,
            ),
            (
              key: const Key('profile_row_birthdate'),
              label: 'Tanggal Lahir',
              value: user?.birthDate ?? '1996-05-14',
              isMuted: false,
              valueColor: null,
              onTap: _openEditProfileSheet,
            ),
            (
              key: const Key('profile_row_nik'),
              label: 'NIK (16 Digit)',
              value: hasNik ? nik : 'Belum Dilengkapi',
              isMuted: false,
              valueColor: hasNik ? colors.success : colors.warning,
              onTap: hasNik
                  ? () => _openKtpPreviewDialog(user, nik)
                  : _openCompleteNikSheet,
            ),
            (
              key: const Key('profile_row_phone'),
              label: 'No. Handphone',
              value: user?.phone ?? '-',
              isMuted: false,
              valueColor: null,
              onTap: _openEditProfileSheet,
            ),
            (
              key: const Key('profile_row_email'),
              label: 'Email',
              value: user?.email ?? '-',
              isMuted: false,
              valueColor: null,
              onTap: () => FloatingToast.show(
                context,
                message: 'Email terverifikasi dan terikat dengan akun Servio.',
                type: ToastType.info,
              ),
            ),
            (
              key: const Key('profile_row_id'),
              label: 'ID Akun',
              value: user?.id ?? '-',
              isMuted: true,
              valueColor: null,
              onTap: null,
            ),
          ];

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GlassContainer(
                  tier: GlassTier.solid,
                  borderRadius: AppRadius.cardAll,
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    children: [
                      InkWell(
                        key: const ValueKey('profile_avatar_btn'),
                        onTap: () => _openAvatarPickerSheet(user),
                        borderRadius: AppRadius.cardAll,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                            vertical: AppSpacing.xs,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  CircleAvatar(
                                    radius: 32,
                                    backgroundColor: colors.skyLight,
                                    child: () {
                                      final resolvedUrl = _resolveAvatarUrl(
                                        user?.avatarUrl,
                                      );
                                      if (resolvedUrl != null) {
                                        return ClipOval(
                                          child: Image.network(
                                            resolvedUrl,
                                            width: 64,
                                            height: 64,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, _, _) =>
                                                _buildFallbackAvatar(
                                                  context,
                                                  user,
                                                ),
                                          ),
                                        );
                                      }
                                      return _buildFallbackAvatar(
                                        context,
                                        user,
                                      );
                                    }(),
                                  ),
                                  Positioned(
                                    right: -2,
                                    bottom: -2,
                                    child: Container(
                                      padding: const EdgeInsets.all(5),
                                      decoration: BoxDecoration(
                                        color: colors.primaryBright,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        PhosphorIconsBold.camera,
                                        size: 12,
                                        color: colors.surfaceElevated,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.xs,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.skyLight,
                                  borderRadius: AppRadius.pillAll,
                                  border: Border.all(
                                    color: colors.primaryBright.withValues(
                                      alpha: 0.25,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  'Ubah',
                                  style: textTheme.microLabel.copyWith(
                                    color: colors.primaryBright,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        user?.name ?? 'Pelanggan Servio',
                        textAlign: TextAlign.center,
                        style: textTheme.h2.copyWith(color: colors.textPrimary),
                      ),
                      if (user?.avatarLabel != null)
                        Text(
                          'Avatar: ${user!.avatarLabel}',
                          style: textTheme.microLabel.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                      const SizedBox(height: AppSpacing.xs),
                      StatusBadge(
                        label: hasNik
                            ? 'Akun & e-KTP Terverifikasi'
                            : 'Akun Terverifikasi',
                        tone: StatusBadgeTone.success,
                        compact: true,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          ServioButton.primary(
                            label: 'Edit Profil',
                            icon: PhosphorIconsRegular.pencilSimple,
                            isExpanded: false,
                            onPressed: _openEditProfileSheet,
                          ),
                          if (!hasNik)
                            ServioButton.secondary(
                              label: 'Lengkapi NIK (16 Digit)',
                              icon: PhosphorIconsRegular.identificationCard,
                              isExpanded: false,
                              onPressed: _openCompleteNikSheet,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                GlassContainer(
                  tier: GlassTier.solid,
                  borderRadius: AppRadius.cardAll,
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < profileRows.length; i++) ...[
                        _ShopeeProfileRow(
                          rowKey: profileRows[i].key,
                          label: profileRows[i].label,
                          value: profileRows[i].value,
                          isMuted: profileRows[i].isMuted,
                          valueColor: profileRows[i].valueColor,
                          onTap: profileRows[i].onTap,
                        ),
                        if (i < profileRows.length - 1)
                          Divider(height: 1, color: colors.border),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                GlassContainer(
                  tier: GlassTier.solid,
                  borderRadius: AppRadius.cardAll,
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (user?.emergencyContact != null) ...[
                        Text(
                          'Kontak Darurat: ${user!.emergencyContact}',
                          style: textTheme.caption.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          ServioButton.outline(
                            label: 'Keamanan',
                            icon: PhosphorIconsRegular.lockKey,
                            isExpanded: false,
                            onPressed: () => Navigator.of(
                              context,
                            ).pushNamed(RouteNames.security),
                          ),
                          ServioButton.outline(
                            key: const ValueKey('profile_ktp_preview_btn'),
                            label: 'Lihat e-KTP',
                            icon: PhosphorIconsRegular.identificationBadge,
                            isExpanded: false,
                            onPressed: () => _openKtpPreviewDialog(user, nik),
                          ),
                          ServioButton.outline(
                            key: const ValueKey('profile_logbook_btn'),
                            label: 'Logbook',
                            icon: PhosphorIconsRegular.notebook,
                            isExpanded: false,
                            onPressed: () => Navigator.of(
                              context,
                            ).pushNamed(RouteNames.history),
                          ),
                          ServioButton.outline(
                            key: const ValueKey('profile_warranties_btn'),
                            label: 'Garansi',
                            icon: PhosphorIconsRegular.shieldCheck,
                            isExpanded: false,
                            onPressed: () => Navigator.of(
                              context,
                            ).pushNamed(RouteNames.warranties),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AddressBookSection(
                  locationController: _location,
                  regionService: widget.regionService,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ShopeeProfileRow extends StatelessWidget {
  const _ShopeeProfileRow({
    this.rowKey,
    required this.label,
    required this.value,
    this.isMuted = false,
    this.valueColor,
    this.onTap,
  });

  final Key? rowKey;
  final String label;
  final String value;
  final bool isMuted;
  final Color? valueColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return InkWell(
      key: rowKey,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Expanded(
              flex: 4,
              child: Text(
                label,
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 5,
              child: Text(
                value,
                textAlign: TextAlign.end,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyPrimary.copyWith(
                  color:
                      valueColor ??
                      (isMuted ? colors.textMuted : colors.textPrimary),
                  fontWeight: isMuted ? FontWeight.w500 : FontWeight.w600,
                ),
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: AppSpacing.xs),
              Icon(
                PhosphorIconsRegular.caretRight,
                size: 16,
                color: colors.textMuted,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
