import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_guards.dart';
import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/form_validators.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../models/app_user.dart';
import '../widgets/auth_curved_gradient_header.dart';
import '../widgets/demo_role_quick_access.dart';
import '../widgets/login_form_section.dart';

/// Unified 1-door login screen for Customer and Worker roles (`SCR-03`).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.session, this.returnUrl});

  final AppSessionController session;
  final String? returnUrl;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _isLoading = true);
    final result = await widget.session.loginWithCredentials(
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.isSuccess && result.role != null) {
      _navigateAfterAuth(result.role!);
      return;
    }

    if (result.requiresVerification) {
      FloatingToast.show(
        context,
        message: result.message ?? 'Akun membutuhkan verifikasi OTP.',
        type: ToastType.warning,
      );
      Navigator.of(context).pushNamed(RouteNames.register);
      return;
    }

    setState(() {
      _errorMessage = result.message ?? 'Email atau kata sandi tidak sesuai';
    });
  }

  Future<void> _handleDemoRole(ServioRole role) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    await widget.session.loginDemoRole(role);
    if (!mounted) return;
    setState(() => _isLoading = false);
    _navigateAfterAuth(role);
  }

  Future<void> _enterGuestMode() async {
    await widget.session.enterGuestMode();
    if (!mounted) return;
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(RouteNames.customerShell, (_) => false);
  }

  Future<void> _handleGoogleLogin() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final res = await widget.session.loginWithGoogleSimulation();
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (res.isSuccess && res.role != null) {
      FloatingToast.show(
        context,
        message: res.message ?? 'Masuk Google berhasil.',
        type: ToastType.success,
      );
      _navigateAfterAuth(res.role!);
    }
  }

  Future<void> _openInlineForgotPasswordSheet() async {
    final resetEmailCtrl = TextEditingController(
      text: _emailController.text.trim(),
    );
    await ServioBottomSheet.show<void>(
      context,
      title: 'Reset Kata Sandi Cepat',
      subtitle: 'Kirim OTP pemulihan atau lanjutkan ke halaman pemulihan',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ServioTextField(
            key: const ValueKey('login_inline_forgot_email_field'),
            controller: resetEmailCtrl,
            label: 'Email Akun',
            hint: 'customer@servio.id',
            prefixIcon: PhosphorIconsRegular.envelope,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: AppSpacing.md),
          ServioButton.primary(
            label: 'Kirim Tautan & OTP Reset',
            onPressed: () async {
              final emailErr = FormValidators.validateEmail(resetEmailCtrl.text);
              if (emailErr != null) {
                FloatingToast.show(context, message: emailErr, type: ToastType.error);
                return;
              }
              final res = await widget.session.startPasswordReset(resetEmailCtrl.text);
              if (!mounted) return;
              Navigator.of(context).pop();
              FloatingToast.show(
                context,
                message: res.message ?? 'Tautan reset dikirim.',
                type: res.isSuccess ? ToastType.success : ToastType.warning,
              );
              if (res.isSuccess) {
                Navigator.of(context).pushNamed(RouteNames.forgotPassword);
              }
            },
          ),
          const SizedBox(height: AppSpacing.xs),
          ServioButton.outline(
            label: 'Buka Halaman Lupa Sandi',
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pushNamed(RouteNames.forgotPassword);
            },
          ),
        ],
      ),
    );
    resetEmailCtrl.dispose();
  }

  void _navigateAfterAuth(ServioRole role) {
    final trimmedReturn = widget.returnUrl?.trim();
    final destination = (trimmedReturn != null && trimmedReturn.isNotEmpty)
        ? RouteGuards.resolveAuthenticatedHome(role, returnUrl: trimmedReturn)
        : switch (role) {
            ServioRole.worker => RouteNames.workerShell,
            ServioRole.customer || ServioRole.guest => RouteNames.customerShell,
          };

    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(destination, (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;

    return Scaffold(
      backgroundColor: colors.pageCanvas(isDark),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthCurvedGradientHeader(
              title: 'Selamat Datang',
              subtitle:
                  'Masuk sebagai Pelanggan atau Teknisi lapangan dalam satu pintu.',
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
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
                            if (widget.session.isAuthenticated &&
                                !widget.session.isGuest) ...[
                              Container(
                                key: const ValueKey(
                                  'login_active_session_banner',
                                ),
                                margin: const EdgeInsets.only(
                                  bottom: AppSpacing.lg,
                                ),
                                padding: AppSpacing.cardPadding,
                                decoration: BoxDecoration(
                                  color: colors.skyLight,
                                  borderRadius: AppRadius.cardAll,
                                  border: Border.all(
                                    color: colors.primaryBright.withValues(
                                      alpha: 0.3,
                                    ),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      'Sesi Aktif: ${widget.session.currentUser?.name ?? 'Pengguna'}',
                                      style: context.servioText.bodyPrimary
                                          .copyWith(
                                            color: colors.textPrimary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      'Anda masih masuk (${widget.session.currentUser?.email ?? ''}). Lanjutkan tanpa login ulang.',
                                      style: context.servioText.caption
                                          .copyWith(
                                            color: colors.textSecondary,
                                          ),
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    ServioButton.primary(
                                      label: 'Lanjutkan ke Aplikasi',
                                      onPressed: () => _navigateAfterAuth(
                                        widget.session.currentRole,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            LoginFormSection(
                              formKey: _formKey,
                              emailController: _emailController,
                              passwordController: _passwordController,
                              isLoading: _isLoading,
                              errorMessage: _errorMessage,
                              onSubmit: _handleLogin,
                              onForgotPassword: _openInlineForgotPasswordSheet,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            ServioButton.outline(
                              key: const ValueKey('login_google_sso_btn'),
                              label: 'Masuk dengan Google (Simulasi)',
                              icon: PhosphorIconsRegular.googleLogo,
                              onPressed: _isLoading ? null : _handleGoogleLogin,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      DemoRoleQuickAccess(
                        isLoading: _isLoading,
                        onSelectRole: _handleDemoRole,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      _AuthLinkRow(
                        prefix: 'Belum punya akun? ',
                        actionLabel: 'Daftar sebagai Pelanggan',
                        color: isDark ? colors.primaryBright : colors.primary,
                        onTap: () => Navigator.of(
                          context,
                        ).pushNamed(RouteNames.register),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      _AuthLinkRow(
                        prefix: 'Teknisi baru dengan undangan bengkel? ',
                        actionLabel: 'Aktivasi di sini',
                        color: isDark ? colors.primaryBright : colors.primary,
                        onTap: () => Navigator.of(
                          context,
                        ).pushNamed(RouteNames.workerInvitation),
                      ),
                      _AuthLinkRow(
                        prefix: 'Ingin bergabung sebagai bengkel / toko? ',
                        actionLabel: 'Daftar Mitra SERVIO',
                        color: isDark ? colors.primaryBright : colors.primary,
                        onTap: () => Navigator.of(
                          context,
                        ).pushNamed(RouteNames.registration),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: InkWell(
                            onTap: _isLoading ? null : _enterGuestMode,
                            borderRadius: AppRadius.pillAll,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: AppSpacing.md,
                              ),
                              child: Text(
                                'Jelajahi sebagai Tamu',
                                style: context.servioText.caption.copyWith(
                                  color: colors.textSecondary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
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

class _AuthLinkRow extends StatelessWidget {
  const _AuthLinkRow({
    required this.prefix,
    required this.actionLabel,
    required this.color,
    required this.onTap,
  });

  final String prefix;
  final String actionLabel;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.inputAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.md,
          ),
          child: Text.rich(
            TextSpan(
              text: prefix,
              style: context.servioText.bodySecondary.copyWith(
                color: colors.textSecondary,
              ),
              children: [
                TextSpan(
                  text: actionLabel,
                  style: context.servioText.bodySecondary.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
