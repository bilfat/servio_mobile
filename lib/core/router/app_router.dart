import 'package:flutter/material.dart';
import 'package:servio_mobile/core/router/route_guards.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/app_spacing.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/core/theme/app_typography.dart';
import 'package:servio_mobile/core/theme/theme_controller.dart';
import 'package:servio_mobile/shared/layouts/focused_page_scaffold.dart';

/// Parsed route arguments passed to [ServioRouteBuilder] callbacks.
class RouteArguments {
  const RouteArguments({
    required this.routeName,
    this.queryParameters = const <String, String>{},
    this.extra,
  });

  final String routeName;
  final Map<String, String> queryParameters;
  final Object? extra;
}

/// Callback signature for constructing a screen widget for a matched route.
typedef ServioRouteBuilder =
    Widget Function(BuildContext context, RouteArguments args);

/// Pluggable route builder registry allowing Tasks 5 & 6 to wire real screens cleanly.
class ServioRouteBuilders {
  const ServioRouteBuilders({
    this.splash,
    this.onboarding,
    this.login,
    this.register,
    this.forgotPassword,
    this.workerInvitation,
    this.customerHome,
    this.workerDashboard,
    this.extraBuilders = const <String, ServioRouteBuilder>{},
  });

  final ServioRouteBuilder? splash;
  final ServioRouteBuilder? onboarding;
  final ServioRouteBuilder? login;
  final ServioRouteBuilder? register;
  final ServioRouteBuilder? forgotPassword;
  final ServioRouteBuilder? workerInvitation;
  final ServioRouteBuilder? customerHome;
  final ServioRouteBuilder? workerDashboard;
  final Map<String, ServioRouteBuilder> extraBuilders;

  /// Resolves a registered builder for [path], or returns `null` if not yet wired.
  ServioRouteBuilder? resolve(String path) {
    return switch (path) {
      RouteNames.splash => splash,
      RouteNames.onboarding => onboarding,
      RouteNames.login => login,
      RouteNames.register => register,
      RouteNames.forgotPassword => forgotPassword,
      RouteNames.workerInvitation || RouteNames.workerActivate =>
        workerInvitation,
      RouteNames.customerHome || RouteNames.customerShell => customerHome,
      RouteNames.workerDashboard || RouteNames.workerShell => workerDashboard,
      _ => extraBuilders[path],
    };
  }
}

/// Central Navigator route generator enforcing [RouteGuards] and bottom-bar rules.
class AppRouter {
  AppRouter({
    required this.sessionController,
    this.themeController,
    this.builders = const ServioRouteBuilders(),
  });

  final AppSessionController sessionController;
  final ThemeController? themeController;
  final ServioRouteBuilders builders;

  /// Generates a [MaterialPageRoute] after applying role-based [RouteGuards].
  Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final rawName = settings.name ?? RouteNames.splash;
    final parsedUri = Uri.tryParse(rawName);
    final requestedPath = RouteNames.extractPath(rawName);
    final redirectPath = RouteGuards.resolveRedirect(
      targetRoute: requestedPath,
      role: sessionController.currentRole,
    );

    final effectivePath = redirectPath ?? requestedPath;
    final queryParameters = redirectPath == null
        ? (parsedUri?.queryParameters ?? const <String, String>{})
        : <String, String>{'returnUrl': requestedPath};

    final args = RouteArguments(
      routeName: effectivePath,
      queryParameters: queryParameters,
      extra: settings.arguments,
    );

    final builder = builders.resolve(effectivePath);
    return MaterialPageRoute<dynamic>(
      settings: RouteSettings(
        name: effectivePath,
        arguments: settings.arguments,
      ),
      builder: (context) {
        if (builder != null) {
          return builder(context, args);
        }
        return _RoutePlaceholderScreen(routePath: effectivePath);
      },
    );
  }
}

class _RoutePlaceholderScreen extends StatelessWidget {
  const _RoutePlaceholderScreen({required this.routePath});

  final String routePath;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final showsBottomBar = RouteNames.showsBottomBar(routePath);

    return FocusedPageScaffold(
      title: 'Servio Route',
      subtitle: routePath,
      showBackButton: Navigator.of(context).canPop(),
      body: Center(
        child: Padding(
          padding: AppSpacing.cardPadding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                routePath,
                style: context.servioText.h2.copyWith(color: colors.textPrimary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                showsBottomBar
                    ? 'Shell Route (Bottom Bar Aktif)'
                    : 'Focused Route (Bottom Bar Tersembunyi)',
                style: context.servioText.bodySecondary.copyWith(
                  color: colors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
