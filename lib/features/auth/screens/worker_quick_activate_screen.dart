import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/form_validators.dart';
import '../../../data/mock/mock_auth_users.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/worker_invitation_preview.dart';

/// Quick Technician Activation page (`/worker/activate`) mirroring Web `worker/activate/page.tsx`.
class WorkerQuickActivateScreen extends StatefulWidget {
  const WorkerQuickActivateScreen({
    super.key,
    required this.session,
    this.initialToken,
  });

  final AppSessionController session;
  final String? initialToken;

  @override
  State<WorkerQuickActivateScreen> createState() =>
      _WorkerQuickActivateScreenState();
}

class _WorkerQuickActivateScreenState extends State<WorkerQuickActivateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tokenController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  WorkerInvitationPreview? _preview;
  bool _isLoading = false;
  bool _activated = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialToken?.trim();
    if (initial != null && initial.isNotEmpty) {
      _tokenController.text = initial;
      if (widget.session.isLiveAuth) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _previewTokenAsync(initial);
        });
      } else {
        _preview = widget.session.previewWorkerInvitation(initial);
      }
    }
  }

  Future<void> _previewTokenAsync(String rawToken) async {
    try {
      final preview = await widget.session.previewWorkerInvitationAsync(rawToken);
      if (!mounted) return;
      setState(() {
        _preview = preview;
        _errorMsg = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _preview = null;
        _errorMsg = e.message;
      });
    }
  }

  @override
  void dispose() {
    _tokenController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _onTokenChanged(String value) {
    if (widget.session.isLiveAuth) {
      setState(() {
        _preview = null;
        _errorMsg = null;
      });
      return;
    }
    final extracted = MockAuthUsers.extractInvitationToken(value);
    setState(() {
      _preview = extracted == null
          ? null
          : widget.session.previewWorkerInvitation(extracted);
      _errorMsg = null;
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _errorMsg = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final token = _tokenController.text.trim();
    if (token.isEmpty) {
      setState(() => _errorMsg = 'Token undangan wajib disertakan.');
      return;
    }

    setState(() => _isLoading = true);
    final res = await widget.session.acceptWorkerQuickActivation(
      token: token,
      password: _passwordController.text,
      confirmPassword: _confirmController.text,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (res.isSuccess) {
      setState(() => _activated = true);
      FloatingToast.show(
        context,
        message: 'Akun Teknisi Berhasil Diaktifkan!',
        type: ToastType.success,
      );
      return;
    }
    setState(() => _errorMsg = res.message);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return FocusedPageScaffold(
      title: 'Aktivasi Akun Teknisi',
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: _activated
              ? _buildSuccessCard(colors, textTheme)
              : _buildFormBody(colors, textTheme),
        ),
      ),
    );
  }

  Widget _buildSuccessCard(dynamic colors, TextTheme textTheme) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.success),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(
            PhosphorIconsFill.checkCircle,
            size: 48,
            color: colors.success,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Akun Teknisi Berhasil Diaktifkan!',
            style: textTheme.h2.copyWith(color: colors.textPrimary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Kata sandi berhasil disimpan dan Anda kini resmi terdaftar di bengkel mitra Servio.',
            style: textTheme.bodySecondary.copyWith(color: colors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          ServioButton.workerHighContrast(
            label: 'Masuk ke Akun',
            icon: PhosphorIconsRegular.signIn,
            onPressed: () => Navigator.of(
              context,
            ).pushNamedAndRemoveUntil(RouteNames.login, (_) => false),
          ),
        ],
      ),
    );
  }

  Widget _buildFormBody(dynamic colors, TextTheme textTheme) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: StatusBadge(
              label: 'Aktivasi Cepat (W06 & W07)',
              icon: PhosphorIconsBold.wrench,
              tone: StatusBadgeTone.success,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Aktivasi Akun Teknisi Bengkel',
            style: textTheme.h1.copyWith(color: colors.textPrimary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Terima undangan bergabung sebagai mitra teknisi Servio (W06 & W07).',
            style: textTheme.bodySecondary.copyWith(color: colors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.md),
          if (_preview != null) ...[
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: colors.successSubtle,
                borderRadius: AppRadius.inputAll,
                border: Border.all(color: colors.success),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bengkel Pengundang: ${_preview!.organizationName}',
                    style: textTheme.bodySecondary.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Penerima: ${_preview!.maskedEmail} · Role: ${_preview!.roleLabel}',
                    style: textTheme.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.warningSubtle,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.warning),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Invarian Single Active Worker',
                  style: textTheme.bodySecondary.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Sesuai aturan bisnis SERVIO, seorang teknisi hanya dapat aktif di 1 bengkel mitra dalam satu waktu.',
                  style: textTheme.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (_errorMsg != null) ...[
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: colors.errorSubtle,
                borderRadius: AppRadius.inputAll,
                border: Border.all(color: colors.error),
              ),
              child: Text(
                _errorMsg!,
                style: textTheme.caption.copyWith(color: colors.error),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          ServioTextField(
            key: const Key('worker_quick_token_field'),
            controller: _tokenController,
            label: 'Token Undangan *',
            hint: 'Masukkan token undangan dari SMS/Email',
            prefixIcon: PhosphorIconsRegular.ticket,
            onChanged: _onTokenChanged,
            validator: (v) =>
                FormValidators.validateRequired(v, 'Token undangan'),
          ),
          if (!widget.session.isLiveAuth) ...[
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: Alignment.centerLeft,
              child: ActionChip(
                label: const Text('Gunakan Demo: INV-TECH-2026'),
                onPressed: () {
                  _tokenController.text = MockAuthUsers.demoInvitationToken;
                  _onTokenChanged(MockAuthUsers.demoInvitationToken);
                },
              ),
            ),
          ] else ...[
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: Alignment.centerLeft,
              child: ServioButton.outline(
                label: 'Periksa Token Undangan',
                icon: PhosphorIconsRegular.magnifyingGlass,
                isExpanded: false,
                onPressed: _isLoading
                    ? null
                    : () => _previewTokenAsync(_tokenController.text),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          ServioTextField(
            key: const Key('worker_quick_password_field'),
            controller: _passwordController,
            label: 'Kata Sandi Baru *',
            hint: 'Minimal ${AppConstants.minPasswordLength} karakter',
            prefixIcon: PhosphorIconsRegular.lockKey,
            obscureText: true,
            enableObscureToggle: true,
            validator: FormValidators.validatePassword,
          ),
          const SizedBox(height: AppSpacing.sm),
          ServioTextField(
            key: const Key('worker_quick_confirm_field'),
            controller: _confirmController,
            label: 'Konfirmasi Kata Sandi *',
            hint: 'Ketik ulang kata sandi',
            prefixIcon: PhosphorIconsRegular.lockKey,
            obscureText: true,
            enableObscureToggle: true,
            validator: (v) => FormValidators.validateConfirmPassword(
              v,
              _passwordController.text,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          ServioButton.workerHighContrast(
            label: 'Aktifkan Akun & Terima Undangan Bengkel',
            icon: PhosphorIconsBold.checkCircle,
            isLoading: _isLoading,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

