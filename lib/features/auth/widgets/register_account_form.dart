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
import 'terms_privacy_sheet.dart';

/// Step 1 of Customer Opsi B registration: account fields, password strength, and terms.
class RegisterAccountForm extends StatefulWidget {
  const RegisterAccountForm({
    super.key,
    required this.formKey,
    required this.fullNameController,
    required this.emailController,
    required this.phoneController,
    required this.passwordController,
    required this.confirmPasswordController,
    required this.termsAgreed,
    required this.onTermsChanged,
    required this.isLoading,
    required this.onSubmit,
    this.errorMessage,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController fullNameController;
  final TextEditingController emailController;
  final TextEditingController phoneController;
  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final bool termsAgreed;
  final ValueChanged<bool> onTermsChanged;
  final bool isLoading;
  final VoidCallback onSubmit;
  final String? errorMessage;

  @override
  State<RegisterAccountForm> createState() => _RegisterAccountFormState();
}

class _RegisterAccountFormState extends State<RegisterAccountForm> {
  String _passwordSnapshot = '';

  @override
  void initState() {
    super.initState();
    _passwordSnapshot = widget.passwordController.text;
    widget.passwordController.addListener(_onPasswordChanged);
  }

  @override
  void dispose() {
    widget.passwordController.removeListener(_onPasswordChanged);
    super.dispose();
  }

  void _onPasswordChanged() {
    final next = widget.passwordController.text;
    if (next != _passwordSnapshot) {
      setState(() => _passwordSnapshot = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;

    return Form(
      key: widget.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Buat Akun Pelanggan',
            style: context.servioText.h1.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Daftar cepat 2 langkah. Alamat lengkap & NIK dapat dilengkapi saat pemesanan pertama.',
            style: context.servioText.bodySecondary.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (widget.errorMessage != null && widget.errorMessage!.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: colors.errorSubtle,
                borderRadius: AppRadius.inputAll,
                border: Border.all(color: colors.error.withValues(alpha: 0.4)),
              ),
              child: Text(
                widget.errorMessage!,
                style: context.servioText.caption.copyWith(
                  color: colors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          ServioTextField(
            controller: widget.fullNameController,
            label: 'Nama Lengkap',
            hint: 'Contoh: Siti Aminah',
            prefixIcon: PhosphorIconsRegular.user,
            textInputAction: TextInputAction.next,
            enabled: !widget.isLoading,
            validator: (value) {
              final requiredErr = FormValidators.validateRequired(
                value,
                'Nama lengkap',
              );
              if (requiredErr != null) return requiredErr;
              if (value!.trim().length < 2) {
                return 'Nama lengkap minimal 2 karakter';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          ServioTextField(
            controller: widget.emailController,
            label: 'Email',
            hint: 'nama@email.com',
            prefixIcon: PhosphorIconsRegular.envelopeSimple,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            enabled: !widget.isLoading,
            validator: FormValidators.validateEmail,
          ),
          const SizedBox(height: AppSpacing.md),
          ServioTextField(
            controller: widget.phoneController,
            label: 'Nomor Telepon / WhatsApp',
            hint: '081234567890',
            prefixIcon: PhosphorIconsRegular.phone,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            enabled: !widget.isLoading,
            validator: FormValidators.validatePhone,
          ),
          const SizedBox(height: AppSpacing.md),
          ServioTextField(
            controller: widget.passwordController,
            label: 'Kata Sandi',
            hint: 'Minimal ${AppConstants.minPasswordLength} karakter',
            prefixIcon: PhosphorIconsRegular.lockKey,
            obscureText: true,
            enableObscureToggle: true,
            textInputAction: TextInputAction.next,
            enabled: !widget.isLoading,
            validator: FormValidators.validatePassword,
          ),
          if (_passwordSnapshot.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            _PasswordStrengthBar(password: _passwordSnapshot),
          ],
          const SizedBox(height: AppSpacing.md),
          ServioTextField(
            controller: widget.confirmPasswordController,
            label: 'Konfirmasi Kata Sandi',
            hint: 'Ulangi kata sandi',
            prefixIcon: PhosphorIconsRegular.lockKey,
            obscureText: true,
            enableObscureToggle: true,
            textInputAction: TextInputAction.done,
            enabled: !widget.isLoading,
            validator: (value) => FormValidators.validateConfirmPassword(
              value,
              widget.passwordController.text,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 48,
                height: 48,
                child: Checkbox(
                  value: widget.termsAgreed,
                  onChanged: widget.isLoading
                      ? null
                      : (value) => widget.onTermsChanged(value ?? false),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Saya menyetujui ',
                        style: context.servioText.bodySecondary.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => TermsPrivacySheet.show(context),
                        child: Text(
                          'Syarat & Kebijakan Privasi SERVIO',
                          style: context.servioText.bodySecondary.copyWith(
                            color: isDark
                                ? colors.primaryBright
                                : colors.primary,
                            fontWeight: FontWeight.w700,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          ServioButton.primary(
            label: 'Daftar & Kirim OTP',
            isLoading: widget.isLoading,
            useBrandGradient: true,
            onPressed: widget.termsAgreed ? widget.onSubmit : null,
          ),
        ],
      ),
    );
  }
}

class _PasswordStrengthBar extends StatelessWidget {
  const _PasswordStrengthBar({required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final hasLength = password.length >= AppConstants.minPasswordLength;
    final hasDigit = RegExp(r'[0-9]').hasMatch(password);
    final hasUpperOrSymbol = RegExp(r'[A-Z!@#$%^&*(),.?":{}|<>]').hasMatch(
      password,
    );

    final score =
        (hasLength ? 1 : 0) + (hasDigit ? 1 : 0) + (hasUpperOrSymbol ? 1 : 0);

    final (String label, Color tone, int activeBars) = switch (score) {
      3 => ('Kuat', colors.success, 3),
      2 => ('Sedang', colors.warning, 2),
      _ => ('Lemah (min ${AppConstants.minPasswordLength} karakter)', colors.error, 1),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (int i = 0; i < 3; i++) ...[
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: i < activeBars ? tone : colors.border,
                    borderRadius: AppRadius.pillAll,
                  ),
                ),
              ),
              if (i < 2) const SizedBox(width: AppSpacing.xs),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Kekuatan sandi: $label',
          style: context.servioText.caption.copyWith(
            color: tone,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
