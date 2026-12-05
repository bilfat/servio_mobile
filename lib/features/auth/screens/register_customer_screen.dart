import 'package:flutter/material.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../widgets/otp_verification_step.dart';
import '../widgets/register_account_form.dart';
import '../widgets/register_step_indicator.dart';

/// 2-step Customer Opsi B registration screen (`SCR-04`).
class RegisterCustomerScreen extends StatefulWidget {
  const RegisterCustomerScreen({super.key, required this.session});

  final AppSessionController session;

  @override
  State<RegisterCustomerScreen> createState() => _RegisterCustomerScreenState();
}

class _RegisterCustomerScreenState extends State<RegisterCustomerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  int _step = 1;
  bool _termsAgreed = false;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submitStep1() async {
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _isLoading = true);
    final result = await widget.session.startCustomerRegistration(
      fullName: _fullNameController.text,
      email: _emailController.text,
      phone: _phoneController.text,
      password: _passwordController.text,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.isSuccess) {
      setState(() => _step = 2);
      FloatingToast.show(
        context,
        message: result.message ?? 'Kode OTP telah dikirim.',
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
    final result = await widget.session.verifyRegistrationOtp(otp);
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.isSuccess) {
      FloatingToast.show(
        context,
        message: result.message ?? 'Selamat datang di Servio!',
        type: ToastType.success,
      );
      Navigator.of(
        context,
      ).pushNamedAndRemoveUntil(RouteNames.customerShell, (_) => false);
      return;
    }

    setState(() => _errorMessage = result.message);
  }

  Future<void> _resendOtp() async {
    await widget.session.resendRegistrationOtp();
    if (!mounted) return;
    FloatingToast.show(
      context,
      message: 'Kode OTP simulasi telah dikirim ulang.',
      type: ToastType.info,
    );
  }

  @override
  Widget build(BuildContext context) {
    final targetEmail =
        widget.session.pendingRegistrationEmail ?? _emailController.text.trim();
    final targetPhone =
        widget.session.pendingRegistrationPhone ?? _phoneController.text.trim();
    final destinationText = targetPhone.isNotEmpty
        ? '$targetEmail / $targetPhone'
        : targetEmail;

    return FocusedPageScaffold(
      title: 'Daftar Pelanggan',
      onBack: _step == 2
          ? () => setState(() {
              _step = 1;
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
                stepTitles: const ['Data Akun', 'Verifikasi OTP'],
              ),
              const SizedBox(height: AppSpacing.xl),
              if (_step == 1)
                RegisterAccountForm(
                  formKey: _formKey,
                  fullNameController: _fullNameController,
                  emailController: _emailController,
                  phoneController: _phoneController,
                  passwordController: _passwordController,
                  confirmPasswordController: _confirmPasswordController,
                  termsAgreed: _termsAgreed,
                  onTermsChanged: (value) =>
                      setState(() => _termsAgreed = value),
                  isLoading: _isLoading,
                  errorMessage: _errorMessage,
                  onSubmit: _submitStep1,
                )
              else
                OtpVerificationStep(
                  targetDestination: destinationText,
                  isLoading: _isLoading,
                  errorMessage: _errorMessage,
                  onVerifyOtp: _verifyOtp,
                  onResendOtp: _resendOtp,
                  onChangeAccount: () => setState(() {
                    _step = 1;
                    _errorMessage = null;
                  }),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
