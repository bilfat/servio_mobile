import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/form_validators.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../widgets/otp_verification_step.dart';
import '../widgets/register_step_indicator.dart';
import '../widgets/reset_password_form.dart';

/// 4-step OTP password recovery screen (`SCR-05`).
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, required this.session});

  final AppSessionController session;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailFormKey = GlobalKey<FormState>();
  final _resetFormKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  int _step = 1;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final pendingEmail = widget.session.pendingResetEmail;
    if (pendingEmail != null && pendingEmail.isNotEmpty) {
      _emailController.text = pendingEmail;
      _step = 2;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submitEmail() async {
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    if (!(_emailFormKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _isLoading = true);
    final result = await widget.session.startPasswordReset(
      _emailController.text,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.isSuccess) {
      setState(() => _step = 2);
      FloatingToast.show(
        context,
        message: result.message ?? 'Kode pemulihan telah dikirim.',
        type: ToastType.info,
      );
      return;
    }

    setState(() => _errorMessage = result.message);
  }

  Future<void> _verifyOtp(String otp) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final result = await widget.session.verifyPasswordResetOtp(otp);
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.isSuccess) {
      setState(() => _step = 3);
      return;
    }

    setState(() => _errorMessage = result.message);
  }

  Future<void> _resendOtp() async {
    final res = await widget.session.startPasswordReset(
      widget.session.pendingResetEmail ?? _emailController.text,
    );
    if (!mounted) return;
    FloatingToast.show(
      context,
      message:
          res.message ??
          'Kode OTP pemulihan telah dikirim ulang ke email Anda via Servio Mail.',
      type: res.isSuccess ? ToastType.info : ToastType.error,
    );
  }

  Future<void> _submitNewPassword() async {
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    if (!(_resetFormKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _isLoading = true);
    final result = await widget.session.completePasswordReset(
      _newPasswordController.text,
      confirmPassword: _confirmPasswordController.text,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.isSuccess) {
      setState(() => _step = 4);
      return;
    }

    setState(() => _errorMessage = result.message);
  }

  @override
  Widget build(BuildContext context) {
    return FocusedPageScaffold(
      title: 'Lupa Kata Sandi',
      onBack: (_step == 2 || _step == 3)
          ? () => setState(() {
              _step -= 1;
              _errorMessage = null;
            })
          : null,
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RegisterStepIndicator(
                currentStep: _step,
                stepTitles: const [
                  'Email Akun',
                  'Verifikasi OTP',
                  'Kata Sandi Baru',
                  'Selesai',
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              switch (_step) {
                1 => _EmailRecoveryStep(
                  formKey: _emailFormKey,
                  emailController: _emailController,
                  isLoading: _isLoading,
                  errorMessage: _errorMessage,
                  onSubmit: _submitEmail,
                ),
                2 => OtpVerificationStep(
                  targetDestination:
                      widget.session.pendingResetEmail ??
                      _emailController.text.trim(),
                  submitLabel: 'Verifikasi Kode',
                  changeAccountLabel: 'Ganti Email Akun',
                  isLoading: _isLoading,
                  errorMessage: _errorMessage,
                  showSimulationHint: !widget.session.isLiveAuth,
                  onVerifyOtp: _verifyOtp,
                  onResendOtp: _resendOtp,
                  onChangeAccount: () => setState(() {
                    _step = 1;
                    _errorMessage = null;
                  }),
                ),
                3 => ResetPasswordForm(
                  formKey: _resetFormKey,
                  newPasswordController: _newPasswordController,
                  confirmPasswordController: _confirmPasswordController,
                  isLoading: _isLoading,
                  errorMessage: _errorMessage,
                  onSubmit: _submitNewPassword,
                ),
                _ => _RecoverySuccessStep(
                  onGoToLogin: () => Navigator.of(
                    context,
                  ).pushReplacementNamed(RouteNames.login),
                ),
              },
            ],
          ),
        ),
      ),
    );
  }
}

class _EmailRecoveryStep extends StatelessWidget {
  const _EmailRecoveryStep({
    required this.formKey,
    required this.emailController,
    required this.isLoading,
    required this.onSubmit,
    this.errorMessage,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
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
            'Pulihkan Akses Akun',
            style: context.servioText.h1.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Masukkan alamat email akun Servio Anda untuk menerima kode OTP pemulihan.',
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
            controller: emailController,
            label: 'Email Terdaftar',
            hint: 'customer@servio.id',
            prefixIcon: PhosphorIconsRegular.envelopeSimple,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            enabled: !isLoading,
            validator: FormValidators.validateEmail,
            onFieldSubmitted: (_) => onSubmit(),
          ),
          const SizedBox(height: AppSpacing.lg),
          ServioButton.primary(
            label: 'Kirim Kode Pemulihan',
            isLoading: isLoading,
            useBrandGradient: true,
            onPressed: onSubmit,
          ),
        ],
      ),
    );
  }
}

class _RecoverySuccessStep extends StatelessWidget {
  const _RecoverySuccessStep({required this.onGoToLogin});

  final VoidCallback onGoToLogin;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return GlassContainer(
      tier: GlassTier.solid,
      padding: AppSpacing.heroPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: colors.successSubtle,
                shape: BoxShape.circle,
              ),
              child: Icon(
                PhosphorIconsFill.checkCircle,
                size: 36,
                color: colors.success,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Kata Sandi Berhasil Diperbarui',
            textAlign: TextAlign.center,
            style: context.servioText.h2.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Anda kini dapat masuk kembali menggunakan kata sandi baru.',
            textAlign: TextAlign.center,
            style: context.servioText.bodySecondary.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          ServioButton.primary(
            label: 'Masuk ke Akun Sekarang',
            useBrandGradient: true,
            onPressed: onGoToLogin,
          ),
        ],
      ),
    );
  }
}
