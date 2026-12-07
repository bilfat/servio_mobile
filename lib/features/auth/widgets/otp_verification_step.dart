import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/form_validators.dart';
import '../../../data/mock/mock_auth_users.dart';
import '../../../shared/widgets/countdown_timer_pill.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';

/// Reusable 6-digit OTP verification step with 30s resend cooldown and 5-minute validity timer.
class OtpVerificationStep extends StatefulWidget {
  const OtpVerificationStep({
    super.key,
    required this.targetDestination,
    required this.onVerifyOtp,
    required this.onResendOtp,
    this.submitLabel = 'Verifikasi & Masuk',
    this.onChangeAccount,
    this.changeAccountLabel = 'Ubah Data Akun',
    this.isLoading = false,
    this.errorMessage,
    this.showSimulationHint = true,
  });

  final String targetDestination;
  final ValueChanged<String> onVerifyOtp;
  final Future<void> Function() onResendOtp;
  final String submitLabel;
  final VoidCallback? onChangeAccount;
  final String changeAccountLabel;
  final bool isLoading;
  final String? errorMessage;
  final bool showSimulationHint;

  @override
  State<OtpVerificationStep> createState() => _OtpVerificationStepState();
}

class _OtpVerificationStepState extends State<OtpVerificationStep> {
  final _formKey = GlobalKey<FormState>();
  final _otpController = TextEditingController();

  Timer? _countdownTimer;
  int _resendCooldownSeconds = AppConstants.otpCooldownSeconds;
  int _validitySeconds = AppConstants.otpValiditySeconds;

  @override
  void initState() {
    super.initState();
    _startTimers();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  void _startTimers() {
    _countdownTimer?.cancel();
    _resendCooldownSeconds = AppConstants.otpCooldownSeconds;
    _validitySeconds = AppConstants.otpValiditySeconds;

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCooldownSeconds <= 0 && _validitySeconds <= 0) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_resendCooldownSeconds > 0) _resendCooldownSeconds -= 1;
        if (_validitySeconds > 0) _validitySeconds -= 1;
      });
    });
  }

  Future<void> _handleResend() async {
    if (_resendCooldownSeconds > 0 || widget.isLoading) return;
    await widget.onResendOtp();
    if (!mounted) return;
    setState(_startTimers);
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    widget.onVerifyOtp(_otpController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Verifikasi Kode OTP',
            style: context.servioText.h1.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            widget.showSimulationHint
                ? 'Masukkan ${AppConstants.otpLength} digit kode OTP yang dikirim ke ${widget.targetDestination}.'
                : 'Kode OTP ${AppConstants.otpLength} digit telah dikirim ke ${widget.targetDestination} via Servio Mail.',
            style: context.servioText.bodySecondary.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              CountdownTimerPill(
                remainingSeconds: _validitySeconds,
                prefixLabel: 'Berlaku',
                tone: _validitySeconds > 60
                    ? StatusBadgeTone.primary
                    : StatusBadgeTone.warning,
              ),
              if (widget.showSimulationHint)
                InkWell(
                  onTap: widget.isLoading
                      ? null
                      : () => _otpController.text = MockAuthUsers.demoOtpCode,
                  borderRadius: AppRadius.pillAll,
                  child: const StatusBadge(
                    label: 'Kode Simulasi: ${MockAuthUsers.demoOtpCode}',
                    icon: PhosphorIconsRegular.sparkle,
                    tone: StatusBadgeTone.info,
                  ),
                )
              else
                const StatusBadge(
                  label: 'Dikirim via Servio Mail',
                  icon: PhosphorIconsRegular.envelopeSimple,
                  tone: StatusBadgeTone.info,
                ),
            ],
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
            controller: _otpController,
            label: 'Kode OTP (${AppConstants.otpLength} Digit)',
            hint: 'Masukkan 6 digit angka',
            prefixIcon: PhosphorIconsRegular.password,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            maxLength: AppConstants.otpLength,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            enabled: !widget.isLoading,
            validator: FormValidators.validateOtp,
            onFieldSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              TextButton(
                onPressed: (_resendCooldownSeconds > 0 || widget.isLoading)
                    ? null
                    : _handleResend,
                child: const Text('Kirim Ulang Kode'),
              ),
              if (_resendCooldownSeconds > 0)
                Text(
                  'Tunggu ${DateFormatter.formatCountdown(_resendCooldownSeconds)}',
                  style: AppTypography.tabularStyle(
                    context.servioText.caption.copyWith(
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          ServioButton.primary(
            label: widget.submitLabel,
            isLoading: widget.isLoading,
            useBrandGradient: true,
            onPressed: _submit,
          ),
          if (widget.onChangeAccount != null) ...[
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: widget.isLoading ? null : widget.onChangeAccount,
              child: Text(
                widget.changeAccountLabel,
                style: context.servioText.caption.copyWith(
                  color: isDark ? colors.primaryBright : colors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
