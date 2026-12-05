import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/form_validators.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';

/// Email and password form section for [LoginScreen].
class LoginFormSection extends StatelessWidget {
  const LoginFormSection({
    super.key,
    required this.formKey,
    required this.emailController,
    required this.passwordController,
    required this.isLoading,
    required this.onSubmit,
    required this.onForgotPassword,
    this.errorMessage,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool isLoading;
  final VoidCallback onSubmit;
  final VoidCallback onForgotPassword;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;

    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (errorMessage != null && errorMessage!.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: colors.errorSubtle,
                borderRadius: AppRadius.inputAll,
                border: Border.all(color: colors.error.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  Icon(
                    PhosphorIconsFill.warningCircle,
                    size: 18,
                    color: colors.error,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      errorMessage!,
                      style: context.servioText.caption.copyWith(
                        color: colors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          ServioTextField(
            controller: emailController,
            label: 'Email',
            hint: 'nama@email.com',
            prefixIcon: PhosphorIconsRegular.envelopeSimple,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            validator: FormValidators.validateEmail,
            enabled: !isLoading,
          ),
          const SizedBox(height: AppSpacing.md),
          ServioTextField(
            controller: passwordController,
            label: 'Kata Sandi',
            hint: 'Masukkan kata sandi',
            prefixIcon: PhosphorIconsRegular.lockKey,
            obscureText: true,
            enableObscureToggle: true,
            textInputAction: TextInputAction.done,
            validator: (value) =>
                FormValidators.validateRequired(value, 'Kata sandi'),
            onFieldSubmitted: (_) => onSubmit(),
            enabled: !isLoading,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: isLoading ? null : onForgotPassword,
              child: Text(
                'Lupa kata sandi?',
                style: context.servioText.caption.copyWith(
                  color: isDark ? colors.primaryBright : colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          ServioButton.primary(
            label: 'Masuk',
            isLoading: isLoading,
            useBrandGradient: true,
            onPressed: onSubmit,
          ),
        ],
      ),
    );
  }
}
