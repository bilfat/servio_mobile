import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/shopee_order_detail_cards.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../after_sales/controllers/after_sales_controller.dart';
import '../controllers/product_order_controller.dart';
import '../models/product_order_enums.dart';
import '../models/product_order_models.dart';
import '../widgets/pod_gallery_card.dart';
import '../widgets/product_order_actions_section.dart';
import '../widgets/product_order_info_sections.dart';
import '../widgets/product_order_status_stepper.dart';
import '../widgets/product_order_sticky_bar.dart';
import '../widgets/product_order_timeline_address_section.dart';
import '../widgets/shipment_manifest_timeline.dart';

/// Focused `05A` Product Order Detail screen (`CUST-19`, `/orders/products/:orderId`) in Shopee-style layout.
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
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _controller.hasRemoteSupport) {
        unawaited(_controller.syncOrderDetailRemote(widget.orderId));
      }
    });
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  bool _isUnpaidExpired(ProductOrderModel order) {
    if (!order.canonicalStatus.isUnpaid) return false;
    final deadline =
        order.paymentDeadline ?? order.createdAt.add(const Duration(hours: 6));
    return !deadline.isAfter(DateTime.now());
  }

  void _openChat(BuildContext context, ProductOrderModel order) {
    Navigator.of(context).pushNamed(
      RouteNames.chatWith(
        orderId: order.id,
        target: order.merchantName,
        partnerId: order.merchantId,
        partnerName: order.merchantName,
        partnerRole: 'merchant',
        organizationId: order.merchantId,
      ),
    );
  }

  void _openFullTimelineSheet(BuildContext context, ProductOrderModel order) {
    ServioBottomSheet.show<void>(
      context,
      title: 'Status & Manifest Pengiriman',
      subtitle: '${order.orderNumber} · ${order.merchantName}',
      child: Builder(
        builder: (sheetContext) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            ProductOrderStatusStepper(order: order),
            const SizedBox(height: AppSpacing.md),
            ShipmentManifestTimeline(checkpoints: order.checkpoints),
            const SizedBox(height: AppSpacing.md),
            ServioButton.primary(
              label: 'Lacak Pengiriman Lengkap',
              icon: PhosphorIconsRegular.mapPinLine,
              onPressed: () {
                Navigator.of(sheetContext).pop();
                Navigator.of(
                  context,
                ).pushNamed(RouteNames.shipmentTracking(order.shipmentId));
              },
            ),
          ],
        ),
      ),
    );
  }

  _ProductCardHeaderMeta _resolveHeaderMeta(
    ProductOrderModel order,
    bool isUnpaidExpired,
  ) {
    if (isUnpaidExpired) {
      return const _ProductCardHeaderMeta(
        title: 'EXPIRED / DIBATALKAN',
        description:
            'Batas pembayaran 6 jam telah berakhir. Pesanan otomatis dibatalkan.',
        icon: PhosphorIconsFill.xCircle,
        tone: StatusBadgeTone.error,
        stageLabel: 'EXPIRED / DIBATALKAN',
      );
    }

    final status = order.canonicalStatus;
    return switch (status) {
      CanonicalOrderStatus.created || CanonicalOrderStatus.paymentPending =>
        _ProductCardHeaderMeta(
          title: status.labelId,
          description:
              'Segera selesaikan pembayaran sebelum batas waktu 6 jam berakhir.',
          icon: PhosphorIconsFill.clockCountdown,
          tone: StatusBadgeTone.warning,
          stageLabel: 'Tahap ${status.stepIndex + 1} dari 8',
        ),
      CanonicalOrderStatus.confirmed => _ProductCardHeaderMeta(
        title: status.labelId,
        description: 'Pembayaran sah & terverifikasi. Pesanan masuk antrean toko.',
        icon: PhosphorIconsFill.checkCircle,
        tone: StatusBadgeTone.primary,
        stageLabel: 'Tahap 3 dari 8',
      ),
      CanonicalOrderStatus.processing => _ProductCardHeaderMeta(
        title: status.labelId,
        description:
            'Toko sedang menyiapkan dan memeriksa suku cadang pesanan Anda.',
        icon: PhosphorIconsFill.package,
        tone: StatusBadgeTone.primary,
        stageLabel: 'Tahap 4 dari 8',
      ),
      CanonicalOrderStatus.packed => _ProductCardHeaderMeta(
        title: status.labelId,
        description: 'Paket selesai dikemas dan siap diserahkan ke kurir.',
        icon: PhosphorIconsFill.sealCheck,
        tone: StatusBadgeTone.primary,
        stageLabel: 'Tahap 5 dari 8',
      ),
      CanonicalOrderStatus.delivering => _ProductCardHeaderMeta(
        title: status.labelId,
        description: 'Paket sedang diantar via ${order.courier.label}.',
        icon: PhosphorIconsFill.truck,
        tone: StatusBadgeTone.info,
        stageLabel: 'Tahap 6 dari 8',
      ),
      CanonicalOrderStatus.delivered => _ProductCardHeaderMeta(
        title: status.labelId,
        description: 'Paket telah tiba. Konfirmasi penerimaan sebelum 48 jam.',
        icon: PhosphorIconsFill.checkCircle,
        tone: StatusBadgeTone.success,
        stageLabel: 'Tahap 7 dari 8',
      ),
      CanonicalOrderStatus.completed => _ProductCardHeaderMeta(
        title: status.labelId,
        description:
            'Transaksi selesai. Hak garansi resmi produk Anda kini aktif.',
        icon: PhosphorIconsFill.sealCheck,
        tone: StatusBadgeTone.success,
        stageLabel: 'Tahap 8 dari 8',
      ),
      CanonicalOrderStatus.cancelled => _ProductCardHeaderMeta(
        title: status.labelId,
        description: order.refundStatus != null
            ? 'Pesanan dibatalkan · Pengembalian dana ${order.refundStatus} ke S-Pay.'
            : 'Pesanan dibatalkan sebelum pengiriman.',
        icon: PhosphorIconsFill.xCircle,
        tone: StatusBadgeTone.error,
        stageLabel: 'DIBATALKAN',
      ),
    };
  }

  Widget? _resolveHeaderExtraBadge(ProductOrderModel order) {
    if (order.returnRecord != null) {
      return const StatusBadge(
        label: 'Retur Aktif',
        tone: StatusBadgeTone.info,
        compact: true,
      );
    }
    if (order.warrantyClaimId != null) {
      return const StatusBadge(
        label: 'Klaim Garansi',
        tone: StatusBadgeTone.info,
        compact: true,
      );
    }
    if (order.isReviewed && order.customerRating != null) {
      return StatusBadge(
        label: '${order.customerRating}/5 ★',
        tone: StatusBadgeTone.warning,
        compact: true,
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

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
        final resolvedAfterSales =
            widget.afterSalesController ?? _controller.afterSalesController;
        final expired = _isUnpaidExpired(order);
        final headerMeta = _resolveHeaderMeta(order, expired);
        final showPodGallery =
            order.pod != null &&
            (order.canonicalStatus == CanonicalOrderStatus.delivered ||
                order.canonicalStatus == CanonicalOrderStatus.completed);
        final showAfterSalesCard = ProductOrderActionsSection.hasContent(
          order,
          afterSalesController: resolvedAfterSales,
        );

        return FocusedPageScaffold(
          title: 'Detail Pesanan Barang',
          subtitle: '${order.orderNumber} · ${order.merchantName}',
          actions: [
            IconButton(
              onPressed: () => _openChat(context, order),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              tooltip: 'Chat Toko',
              icon: Icon(
                PhosphorIconsRegular.chatDots,
                size: 20,
                color: colors.primaryBright,
              ),
            ),
          ],
          bottomBar: ProductOrderStickyBar(
            controller: _controller,
            order: order,
            isUnpaidExpired: expired,
          ),
          body: RefreshIndicator(
            onRefresh: _controller.hasRemoteSupport
                ? () => _controller.syncOrderDetailRemote(widget.orderId)
                : () async {},
            child: ListView(
              cacheExtent: 600,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              // Card 1: Unified Active Status (>) + Status Extras + Hairline Divider + Address
              OrderTimelineAddressCard(
                activeStatusTitle: headerMeta.title,
                activeStatusDescription: headerMeta.description,
                statusIcon: headerMeta.icon,
                statusTone: headerMeta.tone,
                stageLabel: headerMeta.stageLabel,
                headerExtraBadge: _resolveHeaderExtraBadge(order),
                statusExtraWidget:
                    ProductOrderStatusExtras.hasExtras(order, expired)
                    ? ProductOrderStatusExtras(
                        order: order,
                        isUnpaidExpired: expired,
                        onCountdownExpired: () {
                          if (mounted) setState(() {});
                        },
                      )
                    : null,
                onOpenFullTimeline: () =>
                    _openFullTimelineSheet(context, order),
                addressChild: ProductOrderAddressSection(order: order),
              ),
              if (showPodGallery) ...[
                const SizedBox(height: AppSpacing.md),
                PodGalleryCard(pod: order.pod!),
              ],
              const SizedBox(height: AppSpacing.md),
              // Card 2: Verified Merchant + Order Ref + Ordered Items
              ProductOrderItemsCard(order: order),
              const SizedBox(height: AppSpacing.md),
              // Card 3: Payment Breakdown (ShopeePriceRow flush-right)
              ProductOrderFeeBreakdownCard(order: order),
              if (showAfterSalesCard) ...[
                const SizedBox(height: AppSpacing.md),
                // Card 4: Secondary After-Sales & Digital Documents
                ProductOrderActionsSection(
                  controller: _controller,
                  order: order,
                  checkout: checkout,
                  afterSalesController: resolvedAfterSales,
                ),
              ],
            ],
          ),
          ),
        );
      },
    );
  }
}

class _ProductCardHeaderMeta {
  const _ProductCardHeaderMeta({
    required this.title,
    required this.description,
    required this.icon,
    required this.tone,
    required this.stageLabel,
  });

  final String title;
  final String description;
  final IconData icon;
  final StatusBadgeTone tone;
  final String stageLabel;
}
