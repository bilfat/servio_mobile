import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/state/app_session_controller.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';

/// Modal bottom sheet to update customer display name, phone, bio, gender, birthDate & emergency contact (`CUST-27`).
class EditProfileSheet extends StatefulWidget {
  const EditProfileSheet({super.key, required this.session});

  final AppSessionController session;

  static Future<void> show(
    BuildContext context, {
    required AppSessionController session,
  }) {
    return ServioBottomSheet.show<void>(
      context,
      title: 'Ubah Profil',
      subtitle: 'Perbarui informasi akun pelanggan Anda',
      child: EditProfileSheet(session: session),
    );
  }

  @override
  State<EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<EditProfileSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _bioController;
  late final TextEditingController _birthDateController;
  late final TextEditingController _emergencyController;
  String _gender = 'PEREMPUAN';
  String? _nameError;
  String? _phoneError;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final user = widget.session.currentUser;
    _nameController = TextEditingController(text: user?.name ?? '');
    _phoneController = TextEditingController(text: user?.phone ?? '');
    _bioController = TextEditingController(text: user?.bio ?? '');
    final rawBirth = user?.birthDate?.trim();
    _birthDateController = TextEditingController(
      text: (rawBirth != null && rawBirth.isNotEmpty) ? rawBirth : '1996-05-14',
    );
    _emergencyController = TextEditingController(
      text: user?.emergencyContact ?? '',
    );
    _gender = _normalizeGender(user?.gender);
  }

  String _normalizeGender(String? raw) {
    final normalized = raw?.trim().toUpperCase();
    return switch (normalized) {
      'LAKI_LAKI' || 'LAKI-LAKI' || 'MALE' || 'L' => 'LAKI_LAKI',
      'LAINNYA' || 'OTHER' => 'LAINNYA',
      _ => 'PEREMPUAN',
    };
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    _birthDateController.dispose();
    _emergencyController.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final parsed = DateTime.tryParse(_birthDateController.text.trim());
    final picked = await showDatePicker(
      context: context,
      initialDate: parsed ?? DateTime(1996, 5, 14),
      firstDate: DateTime(1950),
      lastDate: DateTime(2012),
    );
    if (picked == null || !mounted) return;
    final m = picked.month.toString().padLeft(2, '0');
    final d = picked.day.toString().padLeft(2, '0');
    setState(() {
      _birthDateController.text = '${picked.year}-$m-$d';
    });
  }

  Future<void> _save() async {
    if (_isSaving) return;
    setState(() {
      _isSaving = true;
      _nameError = null;
      _phoneError = null;
    });
    final res = await widget.session.updateProfile(
      displayName: _nameController.text,
      phone: _phoneController.text,
      bio: _bioController.text,
      gender: _gender,
      birthDate: _birthDateController.text,
      emergencyContact: _emergencyController.text,
    );
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (!res.isSuccess) {
      final msg = res.message ?? 'Gagal menyimpan profil.';
      setState(() {
        if (msg.toLowerCase().contains('telepon')) {
          _phoneError = msg;
        } else {
          _nameError = msg;
        }
      });
      return;
    }
    FloatingToast.show(
      context,
      message: res.message ?? 'Profil diperbarui.',
      type: ToastType.success,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ServioTextField(
          key: const Key('edit_profile_name_field'),
          controller: _nameController,
          label: 'Nama Tampilan',
          errorText: _nameError,
          prefixIcon: PhosphorIconsRegular.user,
          onChanged: (_) {
            if (_nameError != null) setState(() => _nameError = null);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        ServioTextField(
          key: const Key('edit_profile_phone_field'),
          controller: _phoneController,
          label: 'No. Handphone',
          hint: 'Contoh: 081234567890',
          errorText: _phoneError,
          keyboardType: TextInputType.phone,
          prefixIcon: PhosphorIconsRegular.deviceMobile,
          onChanged: (_) {
            if (_phoneError != null) setState(() => _phoneError = null);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        ServioTextField(
          key: const Key('edit_profile_bio_field'),
          controller: _bioController,
          label: 'Bio Singkat (Opsional)',
          hint: 'Contoh: Pelanggan rumah tangga wilayah Kemang',
          maxLines: 2,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Jenis Kelamin',
          style: textTheme.caption.copyWith(
            color: colors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        DropdownButtonFormField<String>(
          initialValue: _gender,
          isExpanded: true,
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderRadius: AppRadius.inputAll,
              borderSide: BorderSide(color: colors.border),
            ),
          ),
          items: const [
            DropdownMenuItem(value: 'LAKI_LAKI', child: Text('Laki-laki')),
            DropdownMenuItem(value: 'PEREMPUAN', child: Text('Perempuan')),
            DropdownMenuItem(value: 'LAINNYA', child: Text('Lainnya')),
          ],
          onChanged: (val) {
            if (val != null) setState(() => _gender = val);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: ServioTextField(
                controller: _birthDateController,
                label: 'Tanggal Lahir (YYYY-MM-DD)',
                prefixIcon: PhosphorIconsRegular.calendar,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            IconButton(
              key: const Key('edit_profile_birthdate_picker_btn'),
              tooltip: 'Pilih dari kalender',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: _pickBirthDate,
              icon: Icon(
                PhosphorIconsRegular.calendarCheck,
                color: colors.primaryBright,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        ServioTextField(
          controller: _emergencyController,
          label: 'Kontak Darurat (Opsional)',
          hint: 'Contoh: 081112223334',
          prefixIcon: PhosphorIconsRegular.phone,
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Simpan Perubahan',
          icon: PhosphorIconsBold.check,
          isLoading: _isSaving,
          onPressed: _isSaving ? null : _save,
        ),
      ],
    );
  }
}
