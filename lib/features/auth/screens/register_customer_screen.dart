import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/form_validators.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../widgets/auth_curved_gradient_header.dart';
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
  final _kycNikController = TextEditingController();
  final _kycAddressController = TextEditingController();

  int _step = 1;
  bool _termsAgreed = false;
  bool _isLoading = false;
  String? _errorMessage;
  String? _ktpFileLabel;

  @override
  void initState() {
    super.initState();
    final pendingEmail = widget.session.pendingRegistrationEmail;
    final pendingPhone = widget.session.pendingRegistrationPhone;
    if (pendingEmail != null && pendingEmail.isNotEmpty) {
      _emailController.text = pendingEmail;
      if (pendingPhone != null) _phoneController.text = pendingPhone;
      _step = 2;
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _kycNikController.dispose();
    _kycAddressController.dispose();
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
    final nikText = _kycNikController.text.trim();
    if (nikText.isNotEmpty) {
      final nikErr = FormValidators.validateNik(nikText);
      if (nikErr != null) {
        setState(() => _errorMessage = nikErr);
        return;
      }
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final result = await widget.session.verifyRegistrationOtp(
      otp,
      optionalNik: nikText.isEmpty ? null : nikText,
      optionalKtpLabel: widget.session.isLiveAuth ? null : _ktpFileLabel,
      optionalKycAddress: widget.session.isLiveAuth
          ? null
          : _kycAddressController.text.trim(),
    );
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.isSuccess) {
      FloatingToast.show(
        context,
        message: result.message ?? 'Selamat datang di Servio!',
        type: ToastType.success,
      );
      final targetRoute = widget.session.isAuthenticated
          ? RouteNames.customerShell
          : RouteNames.login;
      Navigator.of(
        context,
      ).pushNamedAndRemoveUntil(targetRoute, (_) => false);
      return;
    }

    setState(() => _errorMessage = result.message);
  }

  Future<void> _resendOtp() async {
    final res = await widget.session.resendRegistrationOtp();
    if (!mounted) return;
    FloatingToast.show(
      context,
      message:
          res.message ?? 'Kode OTP telah dikirim ke email Anda via Servio Mail.',
      type: res.isSuccess ? ToastType.info : ToastType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;
    final targetEmail =
        widget.session.pendingRegistrationEmail ?? _emailController.text.trim();
    final targetPhone =
        widget.session.pendingRegistrationPhone ?? _phoneController.text.trim();
    final destinationText = targetPhone.isNotEmpty
        ? '$targetEmail / $targetPhone'
        : targetEmail;

    return Scaffold(
      backgroundColor: colors.pageCanvas(isDark),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthCurvedGradientHeader(
              title: 'Daftar Akun Servio',
              subtitle: _step == 1
                  ? 'Daftar cepat 2 langkah untuk akses teknisi & sparepart tepercaya.'
                  : 'Masukkan kode OTP 6 digit untuk mengaktifkan akun pelangganmu.',
              showBackButton: _step == 2 || Navigator.of(context).canPop(),
              onBack: _step == 2
                  ? () => setState(() {
                      _step = 1;
                      _errorMessage = null;
                    })
                  : null,
            ),
            SafeArea(
              top: false,
              child: Transform.translate(
                offset: const Offset(0, -AppSpacing.lg),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.xl,
                  ),
                  child: Container(
                    padding: AppSpacing.heroPadding,
                    decoration: BoxDecoration(
                      color: colors.surfaceCard,
                      borderRadius: AppRadius.heroAll,
                      border: Border.all(color: colors.border),
                      boxShadow: AppShadows.md(isDark),
                    ),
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
                            confirmPasswordController:
                                _confirmPasswordController,
                            termsAgreed: _termsAgreed,
                            onTermsChanged: (value) =>
                                setState(() => _termsAgreed = value),
                            isLoading: _isLoading,
                            errorMessage: _errorMessage,
                            onSubmit: _submitStep1,
                          )
                        else ...[
                          OtpVerificationStep(
                            targetDestination: destinationText,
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
                          const SizedBox(height: AppSpacing.md),
                          Container(
                            key: const ValueKey('register_otp_ttl_notice'),
                            padding: AppSpacing.cardPadding,
                            decoration: BoxDecoration(
                              color: colors.skyLight,
                              borderRadius: AppRadius.cardAll,
                              border: Border.all(color: colors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const StatusBadge(
                                  label:
                                      'Sesi OTP Disimpan 1 Jam · KYC Opsional',
                                  tone: StatusBadgeTone.info,
                                  compact: true,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  'Data KYC Pelanggan (Opsional)',
                                  style: context.servioText.bodySecondary
                                      .copyWith(
                                        color: colors.textPrimary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                ServioTextField(
                                  key: const ValueKey('register_kyc_nik_field'),
                                  controller: _kycNikController,
                                  label: 'NIK e-KTP 16 Digit (Opsional)',
                                  hint:
                                      'Lewati jika ingin dilengkapi di profil',
                                  keyboardType: TextInputType.number,
                                  prefixIcon:
                                      PhosphorIconsRegular.identificationCard,
                                ),
                                if (!widget.session.isLiveAuth) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  ServioTextField(
                                    key: const ValueKey(
                                      'register_kyc_address_field',
                                    ),
                                    controller: _kycAddressController,
                                    label: 'Alamat Lengkap Domisili (Opsional)',
                                    hint: 'Nama jalan, kelurahan, kota',
                                    prefixIcon: PhosphorIconsRegular.houseLine,
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  OutlinedButton.icon(
                                    key: const ValueKey(
                                      'register_kyc_upload_btn',
                                    ),
                                    onPressed: () {
                                      setState(
                                        () => _ktpFileLabel =
                                            'e-ktp_customer_verified.jpg',
                                      );
                                      FloatingToast.show(
                                        context,
                                        message:
                                            'Foto e-KTP simulasi dilampirkan.',
                                        type: ToastType.info,
                                      );
                                    },
                                    icon: Icon(
                                      _ktpFileLabel != null
                                          ? PhosphorIconsFill.checkCircle
                                          : PhosphorIconsRegular.camera,
                                    ),
                                    label: Text(
                                      _ktpFileLabel != null
                                          ? '$_ktpFileLabel Terlampir ✓'
                                          : 'Unggah Foto e-KTP (Opsional)',
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
