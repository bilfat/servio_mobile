import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/form_validators.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';

/// Profile, password, gender, birthDate, and SOP agreement form for Worker activation.
class WorkerActivationForm extends StatelessWidget {
  const WorkerActivationForm({
    super.key,
    required this.formKey,
    required this.passwordController,
    required this.confirmPasswordController,
    required this.displayNameController,
    required this.phoneController,
    required this.birthDateController,
    required this.gender,
    required this.onGenderChanged,
    required this.sopAgreed,
    required this.onSopChanged,
    required this.onPickBirthDate,
    required this.isLoading,
    required this.onSubmit,
    this.errorMessage,
    this.isStaff = false,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final TextEditingController displayNameController;
  final TextEditingController phoneController;
  final TextEditingController birthDateController;
  final String gender;
  final ValueChanged<String> onGenderChanged;
  final bool sopAgreed;
  final ValueChanged<bool> onSopChanged;
  final VoidCallback onPickBirthDate;
  final bool isLoading;
  final VoidCallback onSubmit;
  final String? errorMessage;
  final bool isStaff;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (errorMessage != null && errorMessage!.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: colors.errorSubtle,
                borderRadius: AppRadius.inputAll,
                border: Border.all(color: colors.error.withValues(alpha: 0.4)),
              ),
              child: Text(
                errorMessage!,
                style: context.servioText.caption.copyWith(
                  color: colors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          ServioTextField(
            controller: passwordController,
            label: isStaff ? 'Kata Sandi Akun Staf' : 'Kata Sandi Akun Teknisi',
            hint: 'Minimal ${AppConstants.minPasswordLength} karakter',
            prefixIcon: PhosphorIconsRegular.lockKey,
            obscureText: true,
            enableObscureToggle: true,
            textInputAction: TextInputAction.next,
            enabled: !isLoading,
            validator: FormValidators.validatePassword,
          ),
          const SizedBox(height: AppSpacing.md),
          ServioTextField(
            controller: confirmPasswordController,
            label: 'Konfirmasi Kata Sandi',
            hint: 'Ulangi kata sandi',
            prefixIcon: PhosphorIconsRegular.lockKey,
            obscureText: true,
            enableObscureToggle: true,
            textInputAction: TextInputAction.next,
            enabled: !isLoading,
            validator: (value) => FormValidators.validateConfirmPassword(
              value,
              passwordController.text,
            ),
          ),
          if (!isStaff) ...[
            const SizedBox(height: AppSpacing.md),
            ServioTextField(
              controller: displayNameController,
              label: 'Nama Lengkap Sesuai KTP',
              hint: 'Nama lengkap Anda',
              prefixIcon: PhosphorIconsRegular.identificationCard,
              textInputAction: TextInputAction.next,
              enabled: !isLoading,
              validator: (value) => FormValidators.validateRequired(
                value,
                'Nama lengkap sesuai KTP',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ServioTextField(
              controller: phoneController,
              label: 'Nomor Telepon / WhatsApp',
              hint: '0812xxxxxxxx',
              prefixIcon: PhosphorIconsRegular.phone,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              enabled: !isLoading,
              validator: (value) {
                if (value == null || value.trim().isEmpty) return null;
                return FormValidators.validatePhone(value);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Jenis Kelamin',
              style: context.servioText.bodySecondary.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs + 2),
            Row(
              children: [
                _GenderChip(
                  label: 'Laki-laki',
                  selected: gender == 'LAKI_LAKI',
                  onTap: () => onGenderChanged('LAKI_LAKI'),
                ),
                const SizedBox(width: AppSpacing.sm),
                _GenderChip(
                  label: 'Perempuan',
                  selected: gender == 'PEREMPUAN',
                  onTap: () => onGenderChanged('PEREMPUAN'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            ServioTextField(
              controller: birthDateController,
              label: 'Tanggal Lahir',
              hint: 'Pilih tanggal lahir (YYYY-MM-DD)',
              prefixIcon: PhosphorIconsRegular.calendarBlank,
              readOnly: true,
              enabled: !isLoading,
              onTap: isLoading ? null : onPickBirthDate,
              validator: (value) =>
                  FormValidators.validateRequired(value, 'Tanggal lahir'),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 48,
                  height: 48,
                  child: Checkbox(
                    value: sopAgreed,
                    onChanged: isLoading
                        ? null
                        : (value) => onSopChanged(value ?? false),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(
                      'Setuju SOP Kerja & Etika Layanan SERVIO (wajib dipatuhi selama bertugas).',
                      style: context.servioText.bodySecondary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          ServioButton.workerHighContrast(
            label: isStaff ? 'Aktifkan Akun Staf' : 'Aktifkan Akun Teknisi',
            icon: PhosphorIconsBold.checkCircle,
            isLoading: isLoading,
            onPressed: (isStaff || sopAgreed) ? onSubmit : null,
          ),
        ],
      ),
    );
  }
}

class _GenderChip extends StatelessWidget {
  const _GenderChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return Expanded(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: ChoiceChip(
          label: Center(child: Text(label)),
          selected: selected,
          onSelected: (_) => onTap(),
          selectedColor: colors.skyLight,
          backgroundColor: colors.surfaceSoft,
          labelStyle: context.servioText.bodySecondary.copyWith(
            color: selected ? colors.primaryBright : colors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
          side: BorderSide(
            color: selected ? colors.primaryBright : colors.border,
          ),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.inputAll),
        ),
      ),
    );
  }
}
