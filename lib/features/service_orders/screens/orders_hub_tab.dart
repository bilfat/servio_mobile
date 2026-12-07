import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../product_orders/controllers/product_order_controller.dart';
import '../controllers/service_order_controller.dart';
import '../models/product_order_summary_model.dart';
import '../models/service_order_models.dart';
import '../widgets/order_status_tabs.dart';
import '../widgets/orders_guest_gate_card.dart';
import '../widgets/product_order_card.dart';
import '../widgets/service_order_card.dart';

/// Complete Tab `Pesanan` Hub (`CUST-12`, `/orders`) unifying `Pesanan Jasa` (`05B`) & `Pesanan Barang` (`05A`).
class OrdersHubTab extends StatefulWidget {
  const OrdersHubTab({
    super.key,
    required this.session,
    this.serviceOrderController,
    this.productOrderController,
    this.initialDomain = OrderHubDomain.service,
    this.initialServiceTab = ServiceOrderHubTab.belumBayar,
    this.initialProductTab = ProductOrderStatus.belumBayar,
    this.showScaffoldAppBar = false,
  });

  final AppSessionController session;
  final ServiceOrderController? serviceOrderController;
  final ProductOrderController? productOrderController;
  final OrderHubDomain initialDomain;
  final ServiceOrderHubTab initialServiceTab;
  final ProductOrderStatus initialProductTab;
  final bool showScaffoldAppBar;

  @override
  State<OrdersHubTab> createState() => _OrdersHubTabState();
}

class _OrdersHubTabState extends State<OrdersHubTab> {
  ServiceOrderController? _ownedController;
  final TextEditingController _searchController = TextEditingController();
  late OrderHubDomain _domain;
  late ServiceOrderHubTab _activeServiceTab;
  late ProductOrderStatus _activeProductTab;
  OrderReviewSubFilter _reviewSubFilter = OrderReviewSubFilter.all;
  String _searchQuery = '';
  bool _isRefreshing = false;
  Timer? _refreshTimer;

  ServiceOrderController get _controller =>
      widget.serviceOrderController ??
      (_ownedController ??= ServiceOrderController());

  @override
  void initState() {
    super.initState();
    _domain = widget.initialDomain;
    _activeServiceTab = widget.initialServiceTab;
    _activeProductTab = widget.initialProductTab;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.session.isGuest) return;
      if (_controller.hasRemoteSupport) {
        unawaited(_controller.syncOrdersFromRemote());
      }
      final productCtrl = widget.productOrderController;
      if (productCtrl != null && productCtrl.hasRemoteSupport) {
        unawaited(productCtrl.syncOrdersFromRemote());
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _searchController.dispose();
    _ownedController?.dispose();
    super.dispose();
  }

  Future<void> _triggerRefresh() async {
    if (_isRefreshing) return;
    AppMotion.lightHaptic();
    if (_controller.hasRemoteSupport ||
        (widget.productOrderController?.hasRemoteSupport ?? false)) {
      setState(() => _isRefreshing = true);
      await Future.wait([
        if (_controller.hasRemoteSupport) _controller.syncOrdersFromRemote(),
        if (widget.productOrderController?.hasRemoteSupport ?? false)
          widget.productOrderController!.syncOrdersFromRemote(),
      ]);
      if (!mounted) return;
      setState(() => _isRefreshing = false);
      FloatingToast.show(
        context,
        message: 'Data pesanan berhasil dimuat ulang.',
        type: ToastType.success,
      );
      return;
    }
    setState(() => _isRefreshing = true);
    _refreshTimer?.cancel();
    _refreshTimer = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() => _isRefreshing = false);
      FloatingToast.show(
        context,
        message: 'Data pesanan berhasil dimuat ulang.',
        type: ToastType.success,
      );
    });
  }

  void _clearSearch() {
    AppMotion.selectionHaptic();
    _searchController.clear();
    setState(() => _searchQuery = '');
  }

  @override
  Widget build(BuildContext context) {
    final content = ListenableBuilder(
      listenable: Listenable.merge([
        widget.session,
        _controller,
        if (widget.productOrderController != null)
          widget.productOrderController!,
      ]),
      builder: (context, _) {
        if (widget.session.isGuest) {
          return ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              widget.showScaffoldAppBar
                  ? AppSpacing.xxl
                  : AppSpacing.bottomNavClearance(context),
            ),
            children: [
              if (!widget.showScaffoldAppBar) ...[
                const _OrdersHubHeader(showShortcuts: false),
                const SizedBox(height: AppSpacing.lg),
              ],
              OrdersGuestGateCard(
                onLoginTap: () =>
                    Navigator.of(context).pushNamed(RouteNames.login),
                onRegisterTap: () =>
                    Navigator.of(context).pushNamed(RouteNames.register),
              ),
            ],
          );
        }

        final serviceOrders = _controller.orders;
        final productOrders =
            widget.productOrderController?.orderSummaries ??
            _controller.productOrders;
        final serviceCounts = {
          for (final tab in ServiceOrderHubTab.values)
            tab: serviceOrders.where(tab.matches).length,
        };
        final productCounts = {
          for (final tab in ProductOrderStatus.values)
            tab: productOrders
                .where((o) => matchesProductOrderTab(o, tab))
                .length,
        };
        final reviewCounts = _computeReviewSubFilterCounts(
          serviceOrders: serviceOrders,
          productOrders: productOrders,
        );

        final filteredService = _domain == OrderHubDomain.service
            ? _filterServiceOrders(serviceOrders)
            : const <ServiceOrderModel>[];
        final filteredProduct = _domain == OrderHubDomain.product
            ? _filterProductOrders(productOrders)
            : const <ProductOrderSummaryModel>[];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _OrdersHubHeader(
                    showTitle: !widget.showScaffoldAppBar,
                    showShortcuts: true,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: ServioTextField(
                            key: const Key('orders_hub_search_field'),
                            controller: _searchController,
                            hint:
                                'Cari #order, layanan/produk, toko, atau resi...',
                            prefixIcon: PhosphorIconsRegular.magnifyingGlass,
                            textInputAction: TextInputAction.search,
                            onChanged: (val) =>
                                setState(() => _searchQuery = val),
                            suffix: _searchQuery.trim().isEmpty
                                ? null
                                : IconButton(
                                    onPressed: _clearSearch,
                                    constraints: const BoxConstraints(
                                      minWidth: 48,
                                      minHeight: 48,
                                    ),
                                    tooltip: 'Bersihkan pencarian',
                                    icon: Icon(
                                      PhosphorIconsRegular.x,
                                      size: 18,
                                      color:
                                          context.servioColors.textSecondary,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        _HeaderShortcutPill(
                          key: const Key('orders_hub_refresh_button'),
                          label: _isRefreshing ? 'Memuat...' : 'Muat Data',
                          icon: PhosphorIconsRegular.arrowsClockwise,
                          onTap: _triggerRefresh,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              OrderStatusTabs(
                domain: _domain,
                onDomainChanged: (next) => setState(() {
                  _domain = next;
                  _reviewSubFilter = OrderReviewSubFilter.all;
                }),
                serviceTotalCount: serviceOrders.length,
                productTotalCount: productOrders.length,
                activeServiceTab: _activeServiceTab,
                onServiceTabChanged: (tab) => setState(() {
                  _activeServiceTab = tab;
                  if (tab != ServiceOrderHubTab.penilaian) {
                    _reviewSubFilter = OrderReviewSubFilter.all;
                  }
                }),
                serviceTabCounts: serviceCounts,
                activeProductTab: _activeProductTab,
                onProductTabChanged: (tab) => setState(() {
                  _activeProductTab = tab;
                  if (tab != ProductOrderStatus.penilaian) {
                    _reviewSubFilter = OrderReviewSubFilter.all;
                  }
                }),
                productTabCounts: productCounts,
                reviewSubFilter: _reviewSubFilter,
                onReviewSubFilterChanged: (filter) =>
                    setState(() => _reviewSubFilter = filter),
                reviewSubFilterCounts: reviewCounts,
              ),
              const SizedBox(height: AppSpacing.xs),
              Divider(height: 1, color: context.servioColors.border),
              Expanded(
                child: _isRefreshing
                    ? const _OrdersShimmerList()
                    : _buildOrderList(
                        context,
                        filteredService: filteredService,
                        filteredProduct: filteredProduct,
                      ),
              ),
            ],
          );
      },
    );

    if (widget.showScaffoldAppBar) {
      return FocusedPageScaffold(
        title: 'Pesanan Saya',
        subtitle: 'Layanan jasa & pengiriman produk',
        body: content,
      );
    }

    final colors = context.servioColors;
    return ColoredBox(
      color: colors.pageCanvas(context.isDarkMode),
      child: SafeArea(bottom: false, child: content),
    );
  }

  Widget _buildOrderList(
    BuildContext context, {
    required List<ServiceOrderModel> filteredService,
    required List<ProductOrderSummaryModel> filteredProduct,
  }) {
    final bottomPad = AppSpacing.bottomNavClearance(context);
    final isService = _domain == OrderHubDomain.service;
    final hasSearch = _searchQuery.trim().isNotEmpty;
    final isEmpty = isService
        ? filteredService.isEmpty
        : filteredProduct.isEmpty;

    if (isEmpty) {
      return ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          bottomPad,
        ),
        children: [
          EmptyStateView(
            icon: hasSearch
                ? PhosphorIconsRegular.magnifyingGlass
                : isService
                ? PhosphorIconsRegular.wrench
                : PhosphorIconsRegular.package,
            title: hasSearch
                ? 'Hasil Pencarian Kosong'
                : isService
                ? 'Belum Ada Pesanan Jasa'
                : 'Belum Ada Pesanan Barang',
            message: hasSearch
                ? 'Tidak ada pesanan yang cocok dengan "${_searchQuery.trim()}".'
                : isService
                ? 'Tidak ada pesanan jasa pada tab "${_activeServiceTab.labelId}".'
                : 'Tidak ada pesanan barang pada tab "${_activeProductTab.labelId}".',
            actionLabel: hasSearch
                ? 'Reset Pencarian'
                : isService
                ? 'Booking Baru'
                : 'Belanja Sparepart',
            onAction: hasSearch
                ? _clearSearch
                : () => Navigator.of(context).pushNamed(
                    isService ? RouteNames.bookingsNew : RouteNames.products,
                  ),
          ),
        ],
      );
    }

    if (isService) {
      final isReviewTab = _activeServiceTab == ServiceOrderHubTab.penilaian;
      return ListView.separated(
        cacheExtent: 600,
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          bottomPad,
        ),
        itemCount: filteredService.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (context, index) {
          final order = filteredService[index];
          return ServiceOrderCard(
            order: order,
            quickActionLabel: isReviewTab
                ? (order.isReviewed ? 'Lihat Ulasan' : 'Beri Ulasan')
                : null,
            quickActionIcon: isReviewTab ? PhosphorIconsRegular.star : null,
            onQuickAction: isReviewTab
                ? () => Navigator.of(
                    context,
                  ).pushNamed(RouteNames.orderReview(order.id))
                : null,
          );
        },
      );
    }

    final isProductReviewTab =
        _activeProductTab == ProductOrderStatus.penilaian;
    return ListView.separated(
      cacheExtent: 600,
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        bottomPad,
      ),
      itemCount: filteredProduct.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        final summary = filteredProduct[index];
        final productController = widget.productOrderController;
        if (productController == null) {
          return ProductOrderCard(
            order: summary,
            quickActionLabel: isProductReviewTab
                ? (summary.isReviewed ? 'Lihat Ulasan' : 'Beri Nilai')
                : null,
            quickActionIcon: isProductReviewTab
                ? PhosphorIconsRegular.star
                : null,
            onQuickAction: isProductReviewTab
                ? () => Navigator.of(
                    context,
                  ).pushNamed(RouteNames.orderReview(summary.id))
                : null,
          );
        }
        return ProductOrderCard(
          order: summary,
          quickActionLabel: isProductReviewTab
              ? (summary.isReviewed ? 'Lihat Ulasan' : 'Beri Nilai')
              : null,
          quickActionIcon: isProductReviewTab
              ? PhosphorIconsRegular.star
              : null,
          onTap: () => Navigator.of(
            context,
          ).pushNamed(RouteNames.productOrderDetail(summary.id)),
          onQuickAction: isProductReviewTab
              ? () => Navigator.of(
                  context,
                ).pushNamed(RouteNames.orderReview(summary.id))
              : () => _handleProductQuickAction(
                  context,
                  controller: productController,
                  summary: summary,
                ),
        );
      },
    );
  }

  void _handleProductQuickAction(
    BuildContext context, {
    required ProductOrderController controller,
    required ProductOrderSummaryModel summary,
  }) {
    final full = controller.findOrderById(summary.id);
    if (full == null) {
      Navigator.of(context).pushNamed(RouteNames.productOrderDetail(summary.id));
      return;
    }
    switch (summary.status) {
      case ProductOrderStatus.belumBayar:
        Navigator.of(
          context,
        ).pushNamed(RouteNames.productPayment(full.checkoutGroupId));
      case ProductOrderStatus.dikirim:
        final target = full.shipmentId.isNotEmpty
            ? RouteNames.shipmentTracking(full.shipmentId)
            : RouteNames.productOrderDetail(full.id);
        Navigator.of(context).pushNamed(target);
      case ProductOrderStatus.penilaian:
        Navigator.of(context).pushNamed(RouteNames.orderReview(full.id));
      case ProductOrderStatus.diproses:
      case ProductOrderStatus.tiba:
      case ProductOrderStatus.selesai:
      case ProductOrderStatus.batal:
        Navigator.of(context).pushNamed(RouteNames.productOrderDetail(full.id));
    }
  }

  Map<OrderReviewSubFilter, int> _computeReviewSubFilterCounts({
    required List<ServiceOrderModel> serviceOrders,
    required List<ProductOrderSummaryModel> productOrders,
  }) {
    final reviewables = _domain == OrderHubDomain.service
        ? serviceOrders
              .where(ServiceOrderHubTab.penilaian.matches)
              .map((o) => o.isReviewed)
              .toList(growable: false)
        : productOrders
              .where((o) => matchesProductOrderTab(o, ProductOrderStatus.penilaian))
              .map((o) => o.isReviewed)
              .toList(growable: false);

    return {
      for (final filter in OrderReviewSubFilter.values)
        filter: reviewables.where(filter.matchesReviewed).length,
    };
  }

  List<ServiceOrderModel> _filterServiceOrders(List<ServiceOrderModel> orders) {
    final q = _searchQuery.trim().toLowerCase();
    return orders
        .where((order) {
          if (!_activeServiceTab.matches(order)) return false;
          if (_activeServiceTab == ServiceOrderHubTab.penilaian &&
              !_reviewSubFilter.matchesReviewed(order.isReviewed)) {
            return false;
          }
          if (q.isEmpty) return true;
          return order.orderNumber.toLowerCase().contains(q) ||
              order.id.toLowerCase().contains(q) ||
              order.serviceTitle.toLowerCase().contains(q) ||
              order.providerName.toLowerCase().contains(q) ||
              (order.workerName?.toLowerCase().contains(q) ?? false) ||
              order.brand.toLowerCase().contains(q);
        })
        .toList(growable: false);
  }

  List<ProductOrderSummaryModel> _filterProductOrders(
    List<ProductOrderSummaryModel> orders,
  ) {
    final q = _searchQuery.trim().toLowerCase();
    return orders
        .where((order) {
          if (!matchesProductOrderTab(order, _activeProductTab)) return false;
          if (_activeProductTab == ProductOrderStatus.penilaian &&
              !_reviewSubFilter.matchesReviewed(order.isReviewed)) {
            return false;
          }
          if (q.isEmpty) return true;
          return order.orderNumber.toLowerCase().contains(q) ||
              order.id.toLowerCase().contains(q) ||
              order.merchantName.toLowerCase().contains(q) ||
              order.trackingCode.toLowerCase().contains(q) ||
              order.courierName.toLowerCase().contains(q) ||
              order.items.any(
                (it) =>
                    it.title.toLowerCase().contains(q) ||
                    it.variantName.toLowerCase().contains(q),
              );
        })
        .toList(growable: false);
  }
}

class _OrdersHubHeader extends StatelessWidget {
  const _OrdersHubHeader({
    this.showTitle = true,
    required this.showShortcuts,
  });

  final bool showTitle;
  final bool showShortcuts;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: showTitle ? WrapAlignment.spaceBetween : WrapAlignment.start,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        children: [
          if (showTitle)
            Text(
              'Pesanan Saya',
              style: textTheme.h1.copyWith(color: colors.textPrimary),
            ),
          if (showShortcuts)
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                _HeaderShortcutPill(
                  label: 'Garansi & Klaim',
                  icon: PhosphorIconsRegular.shieldCheck,
                  domainKey: 'cleaning',
                  onTap: () =>
                      Navigator.of(context).pushNamed(RouteNames.warranties),
                ),
                _HeaderShortcutPill(
                  label: 'Booking Baru',
                  icon: PhosphorIconsBold.plus,
                  domainKey: 'repair',
                  onTap: () =>
                      Navigator.of(context).pushNamed(RouteNames.bookingsNew),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _HeaderShortcutPill extends StatelessWidget {
  const _HeaderShortcutPill({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.domainKey = 'repair',
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final String domainKey;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final palette = ServioDomainPalette.resolve(colors, domainKey);

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.pillAll,
        child: Ink(
          decoration: BoxDecoration(
            color: palette.background,
            borderRadius: AppRadius.pillAll,
            border: Border.all(
              color: palette.border,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.pillAll,
            child: Center(
              widthFactor: 1.0,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 15, color: palette.foreground),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      label,
                      maxLines: 1,
                      style: textTheme.caption.copyWith(
                        color: palette.foreground,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrdersShimmerList extends StatelessWidget {
  const _OrdersShimmerList();

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.bottomNavClearance(context),
      ),
      itemCount: 3,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (_, _) => GlassContainer(
        tier: GlassTier.solid,
        borderRadius: AppRadius.cardAll,
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 14,
              width: 140,
              decoration: BoxDecoration(
                color: colors.surfaceSoft,
                borderRadius: AppRadius.xsAll,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              height: 18,
              width: double.infinity,
              decoration: BoxDecoration(
                color: colors.surfaceSoft,
                borderRadius: AppRadius.xsAll,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Container(
              height: 14,
              width: 210,
              decoration: BoxDecoration(
                color: colors.surfaceSoft,
                borderRadius: AppRadius.xsAll,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
