import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';

/// Role-based route resolution and access guards (`Guest` vs `Customer` vs `Worker`).
class RouteGuards {
  const RouteGuards._();

  static const Set<String> _publicInfoRoutes = {
    RouteNames.splash,
    RouteNames.onboarding,
    RouteNames.login,
    RouteNames.loginAlias,
    RouteNames.register,
    RouteNames.registerAlias,
    RouteNames.forgotPassword,
    RouteNames.resetPassword,
    RouteNames.workerInvitation,
    RouteNames.workerActivate,
    RouteNames.registration,
    RouteNames.registrationStatus,
    RouteNames.support,
    RouteNames.howItWorks,
    RouteNames.faq,
    RouteNames.contact,
  };

  static const Set<String> _guestAllowedCustomerRoutes = {
    RouteNames.customerHome,
    RouteNames.customerShell,
    RouteNames.smartDiscovery,
    RouteNames.customerAccount,
    RouteNames.search,
    RouteNames.services,
    RouteNames.products,
    RouteNames.categories,
    RouteNames.cart,
  };

  static const List<String> _guestAllowedDynamicPrefixes = [
    '/categories/',
    '/services/',
    '/products/',
    '/providers/',
    '/merchants/',
  ];

  static const Set<String> _customerProtectedRoutes = {
    RouteNames.customerOrders,
    RouteNames.notifications,
    RouteNames.checkoutProducts,
    RouteNames.chat,
    RouteNames.bookings,
    RouteNames.bookingsNew,
    RouteNames.spay,
    RouteNames.loyalty,
    RouteNames.warranties,
    RouteNames.returns,
    RouteNames.returnsNew,
    RouteNames.maintenance,
    RouteNames.history,
    RouteNames.favorites,
    RouteNames.recommendations,
    RouteNames.customerProfile,
    RouteNames.customerSettings,
    RouteNames.profileAddresses,
    RouteNames.security,
  };

  /// Determines the initial route after Splash completes initialization.
  static String resolveInitialRoute(AppSessionController session) {
    if (session.isCustomer) {
      return RouteNames.customerHome;
    }
    if (session.isWorker) {
      return RouteNames.workerDashboard;
    }
    if (!session.hasSeenOnboarding) {
      return RouteNames.onboarding;
    }
    return RouteNames.login;
  }

  /// Resolves the destination route immediately after authentication succeeds.
  static String resolveAuthenticatedHome(
    ServioRole role, {
    String? returnUrl,
  }) {
    final trimmedReturn = returnUrl?.trim();
    if (role == ServioRole.worker) {
      if (trimmedReturn != null &&
          trimmedReturn.startsWith('/worker') &&
          trimmedReturn != RouteNames.workerActivate) {
        return trimmedReturn;
      }
      return RouteNames.workerDashboard;
    }

    if (role == ServioRole.customer) {
      if (trimmedReturn != null &&
          trimmedReturn.isNotEmpty &&
          !trimmedReturn.startsWith('/worker') &&
          !trimmedReturn.startsWith('/auth')) {
        return trimmedReturn;
      }
      return RouteNames.customerHome;
    }

    return RouteNames.customerHome;
  }

  /// Returns `true` if [routePath] belongs to the authenticated Worker area.
  static bool isWorkerRoute(String routePath) {
    final path = RouteNames.extractPath(routePath);
    if (path == RouteNames.workerActivate) return false;
    return path.startsWith('/worker');
  }

  /// Returns `true` if [routePath] requires an authenticated Customer session.
  static bool isCustomerProtectedRoute(String routePath) {
    final path = RouteNames.extractPath(routePath);
    return _customerProtectedRoutes.contains(path) ||
        path.startsWith('/bookings/') ||
        path.startsWith('/orders/') ||
        path.startsWith('/chat/') ||
        path.startsWith('/warranties/') ||
        path.startsWith('/tracking/') ||
        path.startsWith('/quotations/') ||
        path.startsWith('/proof/') ||
        path.startsWith('/completion/') ||
        path.startsWith('/payments/') ||
        path.startsWith('/complaints/') ||
        path.startsWith('/returns/') ||
        path.startsWith('/maintenance/') ||
        path.startsWith('/reviews/');
  }

  /// Evaluates access to [targetRoute] for [role]; returns a redirect path or `null` if allowed.
  static String? resolveRedirect({
    required String targetRoute,
    required ServioRole role,
  }) {
    final path = RouteNames.extractPath(targetRoute);

    if (_publicInfoRoutes.contains(path)) {
      return null;
    }

    if (isWorkerRoute(path)) {
      return switch (role) {
        ServioRole.worker => null,
        ServioRole.customer => RouteNames.customerHome,
        ServioRole.guest => RouteNames.login,
      };
    }

    if (role == ServioRole.worker) {
      return RouteNames.workerDashboard;
    }

    if (role == ServioRole.guest) {
      if (_isGuestAllowedCustomerPath(path)) {
        return null;
      }
      if (isCustomerProtectedRoute(path)) {
        return RouteNames.login;
      }
    }

    return null;
  }

  static bool _isGuestAllowedCustomerPath(String path) {
    if (_guestAllowedCustomerRoutes.contains(path)) {
      return true;
    }
    for (final prefix in _guestAllowedDynamicPrefixes) {
      if (path.startsWith(prefix) && path.length > prefix.length) {
        return true;
      }
    }
    return false;
  }

  /// Convenience check returning `true` when [role] can access [targetRoute] without redirect.
  static bool canAccess(String targetRoute, ServioRole role) {
    return resolveRedirect(targetRoute: targetRoute, role: role) == null;
  }
}
