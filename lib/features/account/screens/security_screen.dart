import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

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
import '../../../shared/widgets/status_badge.dart';
import '../controllers/account_hub_controller.dart';

/// Account security screen: Change Password (min 8) & Active Device Sessions (`/security`, `CUST-27`).
class SecurityScreen extends StatefulWidget {
  const SecurityScreen({
    super.key,
    required this.session,
    this.accountController,
  });

  final AppSessionController session;
  final AccountHubController? accountController;

  @override
  State<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends State<SecurityScreen> {
  AccountHubController? _ownedAccount;
  final TextEditingController _oldPwdController = TextEditingController();
  final TextEditingController _newPwdController = TextEditingController();
  final TextEditingController _confirmPwdController = TextEditingController();
  String? _oldErr;
  String? _newErr;
  String? _confirmErr;

  AccountHubController get _account =>
      widget.accountController ?? (_ownedAccount ??= AccountHubController());

  @override
  void dispose() {
    _oldPwdController.dispose();
    _newPwdController.dispose();
    _confirmPwdController.dispose();
    _ownedAccount?.dispose();
    super.dispose();
  }

  Future<bool> _confirmRevokeDialog({
    required String title,
    required String message,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Batal'),
          ),
          ServioButton.primary(
            label: 'Ya, Cabut',
            isExpanded: false,
            onPressed: () => Navigator.of(dialogCtx).pop(true),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _submitPasswordChange() async {
    final oldVal = _oldPwdController.text;
    final newVal = _newPwdController.text;
    final confirmVal = _confirmPwdController.text;

    setState(() {
      _oldErr = FormValidators.validateRequired(oldVal, 'Kata sandi lama');
      _newErr = FormValidators.validatePassword(newVal);
      _confirmErr = FormValidators.validateConfirmPassword(confirmVal, newVal);
    });
    if (_oldErr != null || _newErr != null || _confirmErr != null) return;

    final res = await widget.session.changePassword(
      oldPassword: oldVal,
      newPassword: newVal,
    );
    if (!mounted) return;
    if (!res.isSuccess) {
      setState(() => _oldErr = res.message);
      return;
    }

    _account.revokeOtherDeviceSessions();
    _oldPwdController.clear();
    _newPwdController.clear();
    _confirmPwdController.clear();
    FloatingToast.show(
      context,
      message: res.message ?? 'Kata sandi diperbarui.',
      type: ToastType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FocusedPageScaffold(
      title: 'Keamanan & Sesi Perangkat',
      subtitle: 'Ubah kata sandi akun dan kelola perangkat terhubung',
      body: ListenableBuilder(
        listenable: Listenable.merge([widget.session, _account]),
        builder: (context, _) {
          final colors = context.servioColors;
          final textTheme = context.servioText;
          final sessions = _account.deviceSessions;
          final googleLinked = widget.session.currentUser?.googleLinked ?? false;

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              GlassContainer(
                tier: GlassTier.solid,
                borderRadius: AppRadius.cardAll,
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Ubah Kata Sandi',
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Mengubah kata sandi otomatis mencabut akses di seluruh perangkat lainnya.',
                      style: textTheme.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ServioTextField(
                      key: const Key('security_old_password_field'),
                      controller: _oldPwdController,
                      label: 'Kata Sandi Lama',
                      obscureText: true,
                      enableObscureToggle: true,
                      errorText: _oldErr,
                      prefixIcon: PhosphorIconsRegular.lock,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ServioTextField(
                      key: const Key('security_new_password_field'),
                      controller: _newPwdController,
                      label: 'Kata Sandi Baru (Min. 8 Karakter)',
                      obscureText: true,
                      enableObscureToggle: true,
                      errorText: _newErr,
                      prefixIcon: PhosphorIconsRegular.lockKey,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ServioTextField(
                      key: const Key('security_confirm_password_field'),
                      controller: _confirmPwdController,
                      label: 'Konfirmasi Kata Sandi Baru',
                      obscureText: true,
                      enableObscureToggle: true,
                      errorText: _confirmErr,
                      prefixIcon: PhosphorIconsRegular.checkCircle,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    ServioButton.primary(
                      label: 'Simpan Kata Sandi',
                      icon: PhosphorIconsBold.check,
                      onPressed: _submitPasswordChange,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    Text(
                      'Sesi Perangkat Aktif (${sessions.length})',
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                    if (sessions.length > 1)
                      ServioButton.outline(
                        label: 'Cabut Semua Sesi Lain',
                        isExpanded: false,
                        onPressed: () async {
                          final ok = await _confirmRevokeDialog(
                            title: 'Cabut Semua Sesi Lain?',
                            message:
                                'Seluruh perangkat lain akan keluar dan perlu masuk ulang.',
                          );
                          if (!ok || !context.mounted) return;
                          _account.revokeOtherDeviceSessions();
                          FloatingToast.show(
                            context,
                            message: 'Seluruh sesi perangkat lain dicabut.',
                            type: ToastType.info,
                          );
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              for (final dev in sessions) ...[
                GlassContainer(
                  tier: GlassTier.solid,
                  borderRadius: AppRadius.cardAll,
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.xs,
                          children: [
                            Text(
                              dev.deviceName,
                              style: textTheme.bodyPrimary.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (dev.isCurrent)
                              const StatusBadge(
                                label: 'Perangkat Ini',
                                tone: StatusBadgeTone.success,
                                compact: true,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'IP ${dev.ipAddress} · ${dev.lastActiveLabel}',
                        style: textTheme.caption.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                      if (!dev.isCurrent) ...[
                        const SizedBox(height: AppSpacing.md),
                        ServioButton.outline(
                          label: 'Cabut Akses',
                          isExpanded: false,
                          onPressed: () async {
                            final ok = await _confirmRevokeDialog(
                              title: 'Cabut Akses Perangkat?',
                              message:
                                  'Sesi pada "${dev.deviceName}" akan segera diakhiri.',
                            );
                            if (!ok || !context.mounted) return;
                            _account.revokeDeviceSession(dev.id);
                            FloatingToast.show(
                              context,
                              message: 'Akses perangkat dicabut.',
                              type: ToastType.info,
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              const SizedBox(height: AppSpacing.md),
              GlassContainer(
                key: const Key('security_google_sso_card'),
                tier: GlassTier.solid,
                borderRadius: AppRadius.cardAll,
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                PhosphorIconsRegular.googleLogo,
                                size: 20,
                                color: colors.primaryBright,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                'Tautan Google SSO',
                                style: textTheme.bodyPrimary.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          StatusBadge(
                            label: googleLinked ? 'Terhubung' : 'Belum Terhubung',
                            tone: googleLinked
                                ? StatusBadgeTone.success
                                : StatusBadgeTone.neutral,
                            compact: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      googleLinked
                          ? 'Akun Google Anda aktif untuk masuk satu ketukan.'
                          : 'Hubungkan akun Google Anda untuk akses login cepat.',
                      style: textTheme.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ServioButton.outline(
                      key: const Key('security_google_sso_toggle_btn'),
                      label: googleLinked
                          ? 'Putuskan Google'
                          : 'Tautkan Google',
                      isExpanded: false,
                      onPressed: () {
                        widget.session.setGoogleSsoLinked(!googleLinked);
                        FloatingToast.show(
                          context,
                          message: googleLinked
                              ? 'Tautan Google SSO diputuskan.'
                              : 'Akun Google SSO berhasil ditautkan.',
                          type: ToastType.info,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
