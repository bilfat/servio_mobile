import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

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
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../auth/models/app_user.dart';
import '../widgets/address_book_section.dart';
import '../widgets/edit_profile_sheet.dart';

/// Shopee-style `Ubah Profil` screen (`/profile`) with centered avatar, grouped inline rows & Address Book.
class ProfileDetailScreen extends StatefulWidget {
  const ProfileDetailScreen({
    super.key,
    required this.session,
    this.locationController,
  });

  final AppSessionController session;
  final LocationController? locationController;

  @override
  State<ProfileDetailScreen> createState() => _ProfileDetailScreenState();
}

class _ProfileDetailScreenState extends State<ProfileDetailScreen> {
  LocationController? _ownedLocation;

  LocationController get _location =>
      widget.locationController ?? (_ownedLocation ??= LocationController());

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
      child: _CompleteNikSheet(session: widget.session),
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
      subtitle: 'Pilih avatar simulasi atau hapus foto profil aktif',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final label in presets) ...[
            ServioButton.outline(
              label: label,
              icon: PhosphorIconsRegular.userCircle,
              onPressed: () async {
                await widget.session.updateProfile(
                  displayName: currentName,
                  avatarLabel: label,
                );
                if (!mounted) return;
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
                                    child: user?.avatarLabel != null
                                        ? Text(
                                            user!.avatarLabel!
                                                .substring(
                                                  0,
                                                  user.avatarLabel!.length >= 2
                                                      ? 2
                                                      : 1,
                                                )
                                                .toUpperCase(),
                                            style: textTheme.h2.copyWith(
                                              color: colors.primaryBright,
                                            ),
                                          )
                                        : Icon(
                                            PhosphorIconsFill.userCircle,
                                            size: 40,
                                            color: colors.primaryBright,
                                          ),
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
                AddressBookSection(locationController: _location),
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

class _CompleteNikSheet extends StatefulWidget {
  const _CompleteNikSheet({required this.session});

  final AppSessionController session;

  @override
  State<_CompleteNikSheet> createState() => _CompleteNikSheetState();
}

class _CompleteNikSheetState extends State<_CompleteNikSheet> {
  final TextEditingController _nikController = TextEditingController();
  String? _errorMsg;

  @override
  void dispose() {
    _nikController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final res = await widget.session.completeNik(_nikController.text);
    if (!mounted) return;
    if (!res.isSuccess) {
      setState(() => _errorMsg = res.message);
      return;
    }
    FloatingToast.show(
      context,
      message: res.message ?? 'NIK tersimpan permanen.',
      type: ToastType.success,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ServioTextField(
          key: const Key('complete_nik_field'),
          controller: _nikController,
          label: 'Nomor Induk Kependudukan (NIK)',
          hint: 'Masukkan 16 digit angka e-KTP',
          errorText: _errorMsg,
          maxLength: 16,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (_) {
            if (_errorMsg != null) setState(() => _errorMsg = null);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        ServioButton.primary(
          label: 'Simpan NIK Permanen',
          icon: PhosphorIconsBold.shieldCheck,
          onPressed: _submit,
        ),
      ],
    );
  }
}
