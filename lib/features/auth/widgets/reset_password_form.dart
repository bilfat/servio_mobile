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

/// Step 3 of password recovery: new password + confirmation form.
class ResetPasswordForm extends StatelessWidget {
  const ResetPasswordForm({
    super.key,
    required this.formKey,
    required this.newPasswordController,
    required this.confirmPasswordController,
    required this.isLoading,
    required this.onSubmit,
    this.errorMessage,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController newPasswordController;
  final TextEditingController confirmPasswordController;
  final bool isLoading;
  final VoidCallback onSubmit;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Buat Kata Sandi Baru',
            style: context.servioText.h1.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Gunakan minimal ${AppConstants.minPasswordLength} karakter untuk keamanan akun Anda.',
            style: context.servioText.bodySecondary.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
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
            controller: newPasswordController,
            label: 'Kata Sandi Baru',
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
            label: 'Konfirmasi Kata Sandi Baru',
            hint: 'Ulangi kata sandi baru',
            prefixIcon: PhosphorIconsRegular.lockKey,
            obscureText: true,
            enableObscureToggle: true,
            textInputAction: TextInputAction.done,
            enabled: !isLoading,
            validator: (value) => FormValidators.validateConfirmPassword(
              value,
              newPasswordController.text,
            ),
            onFieldSubmitted: (_) => onSubmit(),
          ),
          const SizedBox(height: AppSpacing.lg),
          ServioButton.primary(
            label: 'Simpan Kata Sandi Baru',
            isLoading: isLoading,
            useBrandGradient: true,
            onPressed: onSubmit,
          ),
        ],
      ),
    );
  }
}
