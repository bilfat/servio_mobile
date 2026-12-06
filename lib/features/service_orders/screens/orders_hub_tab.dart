import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/empty_state_view.dart';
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
  });

  final AppSessionController session;
  final ServiceOrderController? serviceOrderController;
  final ProductOrderController? productOrderController;
  final OrderHubDomain initialDomain;
  final ServiceOrderHubTab initialServiceTab;
  final ProductOrderStatus initialProductTab;

  @override
  State<OrdersHubTab> createState() => _OrdersHubTabState();
}

class _OrdersHubTabState extends State<OrdersHubTab> {
  ServiceOrderController? _ownedController;
  late OrderHubDomain _domain;
  late ServiceOrderHubTab _activeServiceTab;
  late ProductOrderStatus _activeProductTab;
  OrderReviewSubFilter _reviewSubFilter = OrderReviewSubFilter.all;

  ServiceOrderController get _controller =>
      widget.serviceOrderController ??
      (_ownedController ??= ServiceOrderController());

  @override
  void initState() {
    super.initState();
    _domain = widget.initialDomain;
    _activeServiceTab = widget.initialServiceTab;
    _activeProductTab = widget.initialProductTab;
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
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
                AppSpacing.bottomNavClearance(context),
              ),
              children: [
                const _OrdersHubHeader(showShortcuts: false),
                const SizedBox(height: AppSpacing.lg),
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
              const Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                child: _OrdersHubHeader(showShortcuts: true),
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
                child: _buildOrderList(
                  context,
                  filteredService: filteredService,
                  filteredProduct: filteredProduct,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildOrderList(
    BuildContext context, {
    required List<ServiceOrderModel> filteredService,
    required List<ProductOrderSummaryModel> filteredProduct,
  }) {
    final bottomPad = AppSpacing.bottomNavClearance(context);
    final isService = _domain == OrderHubDomain.service;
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
            icon: isService
                ? PhosphorIconsRegular.wrench
                : PhosphorIconsRegular.package,
            title: isService
                ? 'Belum Ada Pesanan Jasa'
                : 'Belum Ada Pesanan Barang',
            message: isService
                ? 'Tidak ada pesanan jasa pada tab "${_activeServiceTab.labelId}".'
                : 'Tidak ada pesanan barang pada tab "${_activeProductTab.labelId}".',
            actionLabel: isService ? 'Booking Baru' : 'Belanja Sparepart',
            onAction: () => Navigator.of(context).pushNamed(
              isService ? RouteNames.bookingsNew : RouteNames.products,
            ),
          ),
        ],
      );
    }

    if (isService) {
      final isReviewTab = _activeServiceTab == ServiceOrderHubTab.penilaian;
      return ListView.separated(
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
    return orders
        .where((order) {
          if (!_activeServiceTab.matches(order)) return false;
          if (_activeServiceTab == ServiceOrderHubTab.penilaian) {
            return _reviewSubFilter.matchesReviewed(order.isReviewed);
          }
          return true;
        })
        .toList(growable: false);
  }

  List<ProductOrderSummaryModel> _filterProductOrders(
    List<ProductOrderSummaryModel> orders,
  ) {
    return orders
        .where((order) {
          if (!matchesProductOrderTab(order, _activeProductTab)) return false;
          if (_activeProductTab == ProductOrderStatus.penilaian) {
            return _reviewSubFilter.matchesReviewed(order.isReviewed);
          }
          return true;
        })
        .toList(growable: false);
  }
}

class _OrdersHubHeader extends StatelessWidget {
  const _OrdersHubHeader({required this.showShortcuts});

  final bool showShortcuts;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        children: [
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
                  onTap: () =>
                      Navigator.of(context).pushNamed(RouteNames.warranties),
                ),
                _HeaderShortcutPill(
                  label: 'Booking Baru',
                  icon: PhosphorIconsBold.plus,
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
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.pillAll,
        child: Ink(
          decoration: BoxDecoration(
            color: colors.skyLight,
            borderRadius: AppRadius.pillAll,
            border: Border.all(
              color: colors.primaryBright.withValues(alpha: 0.25),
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
                    Icon(icon, size: 15, color: colors.primaryBright),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      label,
                      maxLines: 1,
                      style: textTheme.caption.copyWith(
                        color: colors.primaryBright,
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
