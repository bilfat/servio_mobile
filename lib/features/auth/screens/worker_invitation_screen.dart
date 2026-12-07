import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/mock/mock_auth_users.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/worker_invitation_preview.dart';
import '../widgets/invitation_preview_card.dart';
import '../widgets/worker_activation_form.dart';

/// Unified Worker invitation lookup and activation screen (`SCR-06`).
class WorkerInvitationScreen extends StatefulWidget {
  const WorkerInvitationScreen({
    super.key,
    required this.session,
    this.initialToken,
  });

  final AppSessionController session;
  final String? initialToken;

  @override
  State<WorkerInvitationScreen> createState() => _WorkerInvitationScreenState();
}

class _WorkerInvitationScreenState extends State<WorkerInvitationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tokenController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _displayNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _birthDateController = TextEditingController();

  WorkerInvitationPreview? _preview;
  String _gender = 'LAKI_LAKI';
  bool _sopAgreed = false;
  bool _isLoading = false;
  bool _showRawToken = false;
  bool _staffActivated = false;
  String? _tokenError;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _birthDateController.text = '1998-05-12';
    final initial = widget.initialToken?.trim();
    if (initial != null && initial.isNotEmpty) {
      _tokenController.text = initial;
      if (widget.session.isLiveAuth) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _inspectTokenAsync(initial);
        });
      } else {
        _applyTokenInspection(initial);
      }
    }
  }

  @override
  void dispose() {
    _tokenController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _displayNameController.dispose();
    _phoneController.dispose();
    _birthDateController.dispose();
    super.dispose();
  }

  void _inspectToken([String? rawInput]) {
    if (widget.session.isLiveAuth) {
      _inspectTokenAsync(rawInput);
      return;
    }
    setState(() => _applyTokenInspection(rawInput));
  }

  Future<void> _inspectTokenAsync([String? rawInput]) async {
    final input = rawInput ?? _tokenController.text;
    final extracted = MockAuthUsers.extractInvitationToken(input);
    if (extracted == null || extracted.isEmpty) {
      setState(() {
        _preview = null;
        _tokenError = 'Token undangan wajib diisi.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _tokenError = null;
      _submitError = null;
    });

    try {
      final preview = await widget.session.previewWorkerInvitationAsync(input);
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        if (preview == null) {
          _preview = null;
          _tokenError = 'Token undangan tidak ditemukan atau telah kedaluwarsa.';
          return;
        }
        _preview = preview;
        if (_tokenController.text != extracted) {
          _tokenController.text = extracted;
          _tokenController.selection = TextSelection.fromPosition(
            TextPosition(offset: _tokenController.text.length),
          );
        }
        _displayNameController.text = preview.workerName;
        _phoneController.text = preview.phone;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _preview = null;
        _tokenError = e.message;
      });
    }
  }

  void _applyTokenInspection([String? rawInput]) {
    final input = rawInput ?? _tokenController.text;
    final extracted = MockAuthUsers.extractInvitationToken(input);
    final preview = widget.session.previewWorkerInvitation(input);

    _submitError = null;
    if (preview == null) {
      _preview = null;
      _tokenError =
          'Token undangan tidak ditemukan atau sudah digunakan. Gunakan ${MockAuthUsers.demoInvitationToken}.';
      return;
    }
    _tokenError = null;
    _preview = preview;
    if (extracted != null && extracted.isNotEmpty) {
      if (_tokenController.text != extracted) {
        _tokenController.text = extracted;
        _tokenController.selection = TextSelection.fromPosition(
          TextPosition(offset: _tokenController.text.length),
        );
      }
    }
    _displayNameController.text = preview.workerName;
    _phoneController.text = preview.phone;
  }

  void _onTokenChanged(String value) {
    if (widget.session.isLiveAuth) {
      if (_preview != null || _tokenError != null) {
        setState(() {
          _preview = null;
          _tokenError = null;
        });
      }
      return;
    }
    final preview = widget.session.previewWorkerInvitation(value);
    if (preview != null) {
      setState(() {
        _tokenError = null;
        _preview = preview;
        _displayNameController.text = preview.workerName;
        _phoneController.text = preview.phone;
      });
    } else if (_preview != null) {
      setState(() {
        _preview = null;
        _tokenError = null;
      });
    }
  }

  Future<void> _pickBirthDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(1995, 8, 17),
      firstDate: DateTime(1950),
      lastDate: DateTime(2010),
    );
    if (picked == null || !mounted) return;

    final month = picked.month.toString().padLeft(2, '0');
    final day = picked.day.toString().padLeft(2, '0');
    setState(() {
      _birthDateController.text = '${picked.year}-$month-$day';
    });
  }

  Future<void> _activateWorker() async {
    FocusScope.of(context).unfocus();
    setState(() => _submitError = null);

    if (_preview == null || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _isLoading = true);
    final result = await widget.session.completeWorkerInvitation(
      token: _preview!.token,
      password: _passwordController.text,
      displayName: _displayNameController.text,
      phone: _phoneController.text,
      gender: _gender,
      birthDate: _birthDateController.text,
      sopAgreed: _sopAgreed,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.isSuccess) {
      if (_preview!.isStaff) {
        setState(() => _staffActivated = true);
        return;
      }
      FloatingToast.show(
        context,
        message: result.message ?? 'Akun Teknisi Berhasil Diaktifkan!',
        type: ToastType.success,
      );
      Navigator.of(
        context,
      ).pushNamedAndRemoveUntil(RouteNames.workerShell, (_) => false);
      return;
    }

    setState(() => _submitError = result.message);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return FocusedPageScaffold(
      title: 'Aktivasi Teknisi',
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: _staffActivated
              ? Container(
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
                        'Akun Staf Berhasil Diaktifkan!',
                        style: context.servioText.h2.copyWith(
                          color: colors.textPrimary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Kata sandi & akun staf internal Anda kini aktif di ${_preview?.organizationName ?? 'SERVIO'}.',
                        style: context.servioText.bodySecondary.copyWith(
                          color: colors.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      ServioButton.workerHighContrast(
                        label: 'Masuk ke Portal Login',
                        icon: PhosphorIconsRegular.signIn,
                        onPressed: () => Navigator.of(
                          context,
                        ).pushNamedAndRemoveUntil(RouteNames.login, (_) => false),
                      ),
                    ],
                  ),
                )
              : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Aktivasi Undangan Bengkel & Staf',
                style: context.servioText.h1.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Tempel tautan undangan atau masukkan kode token dari Provider bengkel atau Admin SERVIO.',
                style: context.servioText.bodySecondary.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              ServioTextField(
                controller: _tokenController,
                label: 'Token atau URL Undangan',
                hint: 'Contoh: INV-TECH-2026 atau URL aktivasi',
                prefixIcon: PhosphorIconsRegular.ticket,
                obscureText: !_showRawToken,
                enableObscureToggle: true,
                textInputAction: TextInputAction.search,
                errorText: _tokenError,
                onChanged: _onTokenChanged,
                onFieldSubmitted: (_) => _inspectToken(),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (!widget.session.isLiveAuth) ...[
                    InkWell(
                      onTap: () =>
                          _inspectToken(MockAuthUsers.demoInvitationToken),
                      borderRadius: AppRadius.pillAll,
                      child: const StatusBadge(
                        label: 'Token Demo: ${MockAuthUsers.demoInvitationToken}',
                        icon: PhosphorIconsRegular.sparkle,
                        tone: StatusBadgeTone.info,
                      ),
                    ),
                    InkWell(
                      onTap: () =>
                          _inspectToken(MockAuthUsers.demoStaffInvitationToken),
                      borderRadius: AppRadius.pillAll,
                      child: const StatusBadge(
                        label: 'Staf: ${MockAuthUsers.demoStaffInvitationToken}',
                        icon: PhosphorIconsRegular.identificationBadge,
                        tone: StatusBadgeTone.primary,
                      ),
                    ),
                  ],
                  ActionChip(
                    key: const ValueKey('worker_invite_token_visibility_btn'),
                    avatar: Icon(
                      _showRawToken
                          ? PhosphorIconsRegular.eyeSlash
                          : PhosphorIconsRegular.eye,
                      size: 16,
                    ),
                    label: Text(
                      _showRawToken ? 'Sembunyikan Token' : 'Tampilkan Token',
                    ),
                    onPressed: () =>
                        setState(() => _showRawToken = !_showRawToken),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              ServioButton.outline(
                label: 'Periksa Undangan',
                icon: PhosphorIconsRegular.magnifyingGlass,
                onPressed: _isLoading ? null : () => _inspectToken(),
              ),
              if (_preview != null) ...[
                const SizedBox(height: AppSpacing.xl),
                InvitationPreviewCard(preview: _preview!),
                const SizedBox(height: AppSpacing.xl),
                WorkerActivationForm(
                  formKey: _formKey,
                  passwordController: _passwordController,
                  confirmPasswordController: _confirmPasswordController,
                  displayNameController: _displayNameController,
                  phoneController: _phoneController,
                  birthDateController: _birthDateController,
                  gender: _gender,
                  onGenderChanged: (value) => setState(() => _gender = value),
                  sopAgreed: _sopAgreed,
                  onSopChanged: (value) => setState(() => _sopAgreed = value),
                  onPickBirthDate: _pickBirthDate,
                  isLoading: _isLoading,
                  errorMessage: _submitError,
                  isStaff: _preview!.isStaff,
                  onSubmit: _activateWorker,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
