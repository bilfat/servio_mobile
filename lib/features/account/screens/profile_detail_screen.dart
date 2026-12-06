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

/// Profile Identity (6 boxes, permanent 16-digit NIK completion) & Address Book CRUD (`/profile`, `CUST-27`).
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

  @override
  Widget build(BuildContext context) {
    return FocusedPageScaffold(
      title: 'Profil & Buku Alamat',
      subtitle: 'Kelola identitas diri dan daftar alamat tersimpan',
      body: ListenableBuilder(
        listenable: Listenable.merge([widget.session, _location]),
        builder: (context, _) {
          final colors = context.servioColors;
          final textTheme = context.servioText;
          final user = widget.session.currentUser;
          final nik = user?.nik;
          final hasNik = nik != null && nik.trim().isNotEmpty;

          final identityBoxes = [
            ('ID Akun', user?.id ?? '-'),
            ('Email', user?.email ?? '-'),
            ('Telepon', user?.phone ?? '-'),
            ('NIK', hasNik ? nik : 'Belum Dilengkapi'),
            ('Status KTP', hasNik ? 'Terverifikasi' : 'Menunggu NIK'),
            ('Gender', user?.gender ?? 'Perempuan'),
            ('Tanggal Lahir', user?.birthDate ?? '1996-05-14'),
          ];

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
                borderRadius: AppRadius.cardAll,
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        InkWell(
                          key: const ValueKey('profile_avatar_btn'),
                          onTap: () => _openAvatarPickerSheet(user),
                          borderRadius: AppRadius.pillAll,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              CircleAvatar(
                                radius: 28,
                                backgroundColor: colors.skyLight,
                                child: user?.avatarLabel != null
                                    ? Text(
                                        user!.avatarLabel!
                                            .substring(0, 2)
                                            .toUpperCase(),
                                        style: textTheme.bodyPrimary.copyWith(
                                          color: colors.primaryBright,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      )
                                    : Icon(
                                        PhosphorIconsFill.userCircle,
                                        size: 36,
                                        color: colors.primaryBright,
                                      ),
                              ),
                              Positioned(
                                right: -2,
                                bottom: -2,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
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
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.name ?? 'Pelanggan Servio',
                                style: textTheme.h2.copyWith(
                                  color: colors.textPrimary,
                                ),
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
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (user?.bio != null && user!.bio!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        user.bio!,
                        style: textTheme.bodySecondary.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final box in identityBoxes)
                          Container(
                            width: 150,
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: colors.surfaceSoft,
                              borderRadius: AppRadius.inputAll,
                              border: Border.all(color: colors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  box.$1,
                                  style: textTheme.microLabel.copyWith(
                                    color: colors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  box.$2,
                                  style: textTheme.caption.copyWith(
                                    color: colors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    if (user?.emergencyContact != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Kontak Darurat: ${user!.emergencyContact}',
                        style: textTheme.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        ServioButton.primary(
                          label: 'Edit Profil',
                          icon: PhosphorIconsRegular.pencilSimple,
                          isExpanded: false,
                          onPressed: () => EditProfileSheet.show(
                            context,
                            session: widget.session,
                          ),
                        ),
                        if (!hasNik)
                          ServioButton.secondary(
                            label: 'Lengkapi NIK (16 Digit)',
                            icon: PhosphorIconsRegular.identificationCard,
                            isExpanded: false,
                            onPressed: _openCompleteNikSheet,
                          ),
                        ServioButton.outline(
                          label: 'Keamanan',
                          icon: PhosphorIconsRegular.lockKey,
                          isExpanded: false,
                          onPressed: () =>
                              Navigator.of(context).pushNamed(RouteNames.security),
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
                          onPressed: () =>
                              Navigator.of(context).pushNamed(RouteNames.history),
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
          );
        },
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
