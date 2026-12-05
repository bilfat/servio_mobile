import 'package:flutter/material.dart';

import '../../../core/router/route_guards.dart';
import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../models/app_user.dart';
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

    return FocusedPageScaffold(
      title: 'Masuk Akun',
      showBackButton: Navigator.of(context).canPop(),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Image.asset(
                    'assets/images/logo_servio.png',
                    width: 40,
                    height: 40,
                    fit: BoxFit.contain,
                    semanticLabel: 'Logo Servio',
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Selamat Datang Kembali',
                          style: context.servioText.h1.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Masuk sebagai Pelanggan atau Teknisi lapangan dalam satu pintu.',
                          style: context.servioText.bodySecondary.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              LoginFormSection(
                formKey: _formKey,
                emailController: _emailController,
                passwordController: _passwordController,
                isLoading: _isLoading,
                errorMessage: _errorMessage,
                onSubmit: _handleLogin,
                onForgotPassword: () =>
                    Navigator.of(context).pushNamed(RouteNames.forgotPassword),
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
                onTap: () =>
                    Navigator.of(context).pushNamed(RouteNames.register),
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
