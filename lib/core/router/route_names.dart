/// Centralized route path constants and bottom-bar visibility helpers.
class RouteNames {
  const RouteNames._();

  // Onboarding & Auth (Bottom Bar Hidden)
  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String login = '/auth/login';
  static const String loginAlias = '/login';
  static const String register = '/auth/register';
  static const String registerAlias = '/register';
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';
  static const String workerInvitation = '/auth/invitation';
  static const String workerActivate = '/worker/activate';

  // Customer Shell & Primary Tabs
  static const String customerHome = '/';

  /// Dedicated route constant for entering the Customer Shell from Onboarding/Guest flows.
  static const String customerShell = '/customer';
  static const String smartDiscovery = '/smart-discovery';
  static const String customerOrders = '/orders';
  static const String notifications = '/notifications';
  static const String customerAccount = '/account';

  // Customer Discovery, Transaction & Account Sub-pages (Bottom Bar Hidden)
  static const String search = '/search';
  static const String services = '/services';
  static const String products = '/products';
  static const String categories = '/categories';
  static const String cart = '/cart';
  static const String checkoutProducts = '/checkout/products';
  static const String chat = '/chat';
  static const String bookings = '/bookings';
  static const String bookingsNew = '/bookings/new';
  static const String spay = '/spay';
  static const String loyalty = '/loyalty';
  static const String warranty = '/warranties';
  static const String warranties = '/warranties';
  static const String returns = '/returns';
  static const String returnsNew = '/returns/new';
  static const String maintenance = '/maintenance';
  static const String history = '/history';
  static const String favorites = '/favorites';
  static const String recommendations = '/recommendations';
  static const String customerProfile = '/profile';
  static const String customerSettings = '/settings';
  static const String profileAddresses = '/profile/addresses';
  static const String security = '/security';
  static const String support = '/support';
  static const String howItWorks = '/how-it-works';
  static const String faq = '/faq';
  static const String contact = '/contact';

  /// Dynamic detail route path for a service category directory.
  static String categoryDetail(String id) => '$categories/$id';

  /// Dynamic detail route path for a service item.
  static String serviceDetail(String id) => '$services/$id';

  /// Dynamic detail route path for a sparepart/product item.
  static String productDetail(String id) => '$products/$id';

  /// Dynamic storefront route path for a service provider.
  static String providerStorefront(String id) => '/providers/$id';

  /// Dynamic storefront route path for a product merchant.
  static String merchantStorefront(String id) => '/merchants/$id';

  /// Dynamic detail route path for a booking record (redirects/opens order detail).
  static String bookingDetail(String id) => '/bookings/$id';

  /// Dynamic detail route path for a 05B service order.
  static String orderDetail(String id) => '$customerOrders/$id';

  /// Dynamic live technician tracking route path for [orderId].
  static String trackingService(String orderId) => '/tracking/service/$orderId';

  /// Dynamic quotation review route path for [id].
  static String quotationDetail(String id) => '/quotations/$id';

  /// Dynamic proof review route path for [orderId].
  static String proofReview(String orderId) => '/proof/$orderId';

  /// Dynamic completion & escrow release route path for [orderId].
  static String serviceCompletion(String orderId) => '/completion/$orderId';

  /// Dynamic service payment gateway route path for [paymentId].
  static String servicePayment(String paymentId) => '/payments/$paymentId';

  /// Dynamic product checkout payment gateway route path for [paymentId].
  static String productPayment(String paymentId) =>
      '/payments/products/$paymentId';

  /// Dynamic detail route path for a `05A` product order.
  static String productOrderDetail(String orderId) =>
      '/orders/products/$orderId';

  /// Dynamic shipment tracking route path for [shipmentId].
  static String shipmentTracking(String shipmentId) =>
      '/tracking/shipment/$shipmentId';

  /// Dynamic chat room route path for [conversationId].
  static String chatRoom(String conversationId) => '$chat/$conversationId';

  /// Dynamic warranty/after-sales case detail route path for [warrantyId].
  static String warrantyDetail(String warrantyId) => '$warranties/$warrantyId';

  /// Dynamic physical return detail route path for [returnId].
  static String returnDetail(String returnId) => '/returns/$returnId';

  /// Dynamic complaint & mediation detail route path for [caseId].
  static String complaintDetail(String caseId) => '/complaints/$caseId';

  /// Dynamic order review route path for [orderId].
  static String orderReview(String orderId) => '/reviews/$orderId';

  /// Dynamic maintenance plan detail route path for [planId].
  static String maintenanceDetail(String planId) => '$maintenance/$planId';

  /// Builds a product checkout route pre-populated with optional selected item keys.
  static String checkoutProductsWith({String? items}) {
    if (items == null || items.trim().isEmpty) {
      return checkoutProducts;
    }
    return Uri(
      path: checkoutProducts,
      queryParameters: {'items': items.trim()},
    ).toString();
  }

  /// Builds a booking wizard route pre-populated with optional service/provider/rebook params.
  static String bookingsNewWith({
    String? serviceId,
    String? providerId,
    String? cityCode,
    String? rebookOrderId,
  }) {
    final params = <String, String>{};
    if (serviceId != null && serviceId.trim().isNotEmpty) {
      params['serviceId'] = serviceId.trim();
    }
    if (providerId != null && providerId.trim().isNotEmpty) {
      params['providerId'] = providerId.trim();
    }
    if (cityCode != null && cityCode.trim().isNotEmpty) {
      params['cityCode'] = cityCode.trim();
    }
    if (rebookOrderId != null && rebookOrderId.trim().isNotEmpty) {
      params['rebookOrderId'] = rebookOrderId.trim();
    }
    if (params.isEmpty) {
      return bookingsNew;
    }
    return Uri(path: bookingsNew, queryParameters: params).toString();
  }

  /// Builds a unified search route with optional query and domain category params.
  static String searchWith({String? query, String? category}) {
    final params = <String, String>{};
    if (query != null && query.trim().isNotEmpty) {
      params['q'] = query.trim();
    }
    if (category != null && category.trim().isNotEmpty) {
      params['category'] = category.trim();
    }
    if (params.isEmpty) {
      return search;
    }
    return Uri(path: search, queryParameters: params).toString();
  }

  /// Builds a products catalog route filtered by [merchantId].
  static String productsByMerchant(String merchantId) {
    return Uri(
      path: products,
      queryParameters: {'merchantId': merchantId},
    ).toString();
  }

  /// Builds `/orders` pre-selecting `product` (`Pesanan Barang`) or `service` (`Pesanan Jasa`).
  static String customerOrdersWith({String? domain}) {
    final trimmed = domain?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return customerOrders;
    }
    return Uri(
      path: customerOrders,
      queryParameters: {'domain': trimmed},
    ).toString();
  }

  /// Builds `/chat` deep-link URL with partner & optional order/catalog context.
  static String chatWith({
    String? roomId,
    String? partnerId,
    String? partnerName,
    String? partnerRole,
    String? organizationId,
    String? orderId,
    String? target,
    String? contextType,
    String? contextId,
    String? contextTitle,
    String? contextSubtitle,
    String? contextRoute,
    String? contextPrice,
    String? contextStatus,
    String? contextThumb,
  }) {
    final params = <String, String>{};
    void put(String key, String? value) {
      final t = value?.trim();
      if (t != null && t.isNotEmpty) {
        params[key] = t;
      }
    }

    put('roomId', roomId);
    put('partnerId', partnerId);
    put('partnerName', partnerName);
    put('partnerRole', partnerRole);
    put('organizationId', organizationId);
    put('orderId', orderId);
    put('target', target);
    put('contextType', contextType);
    put('contextId', contextId);
    put('contextTitle', contextTitle);
    put('contextSubtitle', contextSubtitle);
    put('contextRoute', contextRoute);
    put('contextPrice', contextPrice);
    put('contextStatus', contextStatus);
    put('contextThumb', contextThumb);
    if (params.isEmpty) {
      return chat;
    }
    return Uri(path: chat, queryParameters: params).toString();
  }

  // Worker Shell & Sub-pages
  /// Dedicated route constant for entering the Worker Shell from Auth flows.
  static const String workerShell = '/worker';
  static const String workerDashboard = '/worker/dashboard';
  static const String workerJobs = '/worker/jobs';
  static const String workerChat = '/worker/chat';
  static const String workerProfile = '/worker/profile';
  static const String workerGuide = '/worker/guide';
  static const String workerNotifications = '/worker/notifications';

  /// Dynamic detail route path for a Worker job execution page.
  static String workerJobDetail(String jobId) => '/worker/jobs/$jobId';

  /// Routes that display the Customer floating Telegram bottom bar (`navigasi-menu.md` 3).
  static const Set<String> customerShellRoutes = {
    customerHome,
    customerShell,
    smartDiscovery,
    customerAccount,
  };

  /// Routes that display the Worker floating Telegram bottom bar (`navigasi-menu.md` 3).
  static const Set<String> workerShellRoutes = {
    workerShell,
    workerDashboard,
    workerJobs,
    workerChat,
    workerProfile,
  };

  /// Returns `true` when the floating bottom bar should be visible for [routePath].
  /// Worker portal uses the Website-aligned Sidebar Drawer instead of a bottom bar.
  static bool showsBottomBar(String routePath) {
    final normalized = extractPath(routePath);
    return customerShellRoutes.contains(normalized);
  }

  /// Extracts the normalized path portion from a raw route name (stripping query params).
  static String extractPath(String? rawRouteName) {
    if (rawRouteName == null || rawRouteName.trim().isEmpty) {
      return splash;
    }
    final parsed = Uri.tryParse(rawRouteName.trim());
    if (parsed == null || parsed.path.isEmpty) {
      return rawRouteName.trim();
    }
    return parsed.path;
  }
}
