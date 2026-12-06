import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../after_sales/controllers/after_sales_controller.dart';
import '../controllers/product_order_controller.dart';
import '../models/product_order_models.dart';
import '../widgets/pod_gallery_card.dart';
import '../widgets/product_order_action_sheets.dart';
import '../widgets/product_order_actions_section.dart';
import '../widgets/product_order_info_sections.dart';
import '../widgets/product_order_status_stepper.dart';

/// Focused `05A` Product Order Detail screen (`CUST-19`, `/orders/products/:orderId`).
class ProductOrderDetailScreen extends StatefulWidget {
  const ProductOrderDetailScreen({
    super.key,
    required this.orderId,
    this.productOrderController,
    this.afterSalesController,
  });

  final String orderId;
  final ProductOrderController? productOrderController;
  final AfterSalesController? afterSalesController;

  @override
  State<ProductOrderDetailScreen> createState() =>
      _ProductOrderDetailScreenState();
}

class _ProductOrderDetailScreenState extends State<ProductOrderDetailScreen> {
  ProductOrderController? _ownedController;

  ProductOrderController get _controller =>
      widget.productOrderController ??
      (_ownedController ??= ProductOrderController());

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final order = _controller.findOrderById(widget.orderId);
        if (order == null) {
          return FocusedPageScaffold(
            title: 'Detail Pesanan Barang',
            body: EmptyStateView(
              icon: PhosphorIconsRegular.package,
              title: 'Pesanan Tidak Ditemukan',
              message:
                  'Order barang dengan ID "${widget.orderId}" tidak ditemukan atau telah dihapus.',
              actionLabel: 'Kembali',
              onAction: () => Navigator.of(context).maybePop(),
            ),
          );
        }

        final checkout = _controller.findCheckoutById(order.checkoutGroupId);

        return FocusedPageScaffold(
          title: 'Detail Pesanan Barang',
          subtitle: '${order.orderNumber} · ${order.merchantName}',
          actions: [
            IconButton(
              onPressed: () => Navigator.of(context).pushNamed(
                RouteNames.chat,
                arguments: {
                  'orderId': order.id,
                  'target': order.merchantName,
                  'partnerId': order.merchantId,
                },
              ),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              tooltip: 'Chat Toko',
              icon: Icon(
                PhosphorIconsRegular.chatDots,
                size: 20,
                color: colors.primaryBright,
              ),
            ),
          ],
          body: ListView(
            cacheExtent: 600,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              _OrderHeaderCard(order: order, colors: colors, textTheme: textTheme),
              const SizedBox(height: AppSpacing.md),
              ProductOrderStatusStepper(order: order),
              const SizedBox(height: AppSpacing.md),
              ProductOrderAddressCard(order: order),
              const SizedBox(height: AppSpacing.md),
              ProductOrderItemsCard(order: order),
              const SizedBox(height: AppSpacing.md),
              ProductOrderShippingCard(
                order: order,
                onOpenTracking: () => showTrackingModal(context, order: order),
              ),
              if (order.pod != null) ...[
                const SizedBox(height: AppSpacing.md),
                PodGalleryCard(pod: order.pod!),
              ],
              const SizedBox(height: AppSpacing.md),
              ProductOrderFeeBreakdownCard(order: order),
              const SizedBox(height: AppSpacing.md),
              ProductOrderActionsSection(
                controller: _controller,
                order: order,
                checkout: checkout,
                afterSalesController:
                    widget.afterSalesController ??
                    _controller.afterSalesController,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _OrderHeaderCard extends StatelessWidget {
  const _OrderHeaderCard({
    required this.order,
    required this.colors,
    required this.textTheme,
  });

  final ProductOrderModel order;
  final dynamic colors;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final c = context.servioColors;
    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                order.orderNumber,
                style: AppTypography.tabularStyle(
                  textTheme.h2.copyWith(color: c.textPrimary),
                ),
              ),
              if (order.orderedAtLabel.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  'Dipesan ${order.orderedAtLabel}',
                  style: textTheme.caption.copyWith(color: c.textSecondary),
                ),
              ],
            ],
          ),
          Text(
            order.checkoutGroupId.toUpperCase(),
            style: AppTypography.tabularStyle(
              textTheme.microLabel.copyWith(color: c.primaryBright),
            ),
          ),
        ],
      ),
    );
  }
}
