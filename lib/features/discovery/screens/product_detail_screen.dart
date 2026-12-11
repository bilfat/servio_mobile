import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/state/cart_controller.dart';
import '../../../core/state/location_controller.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/fly_to_cart_overlay.dart';
import '../../account/controllers/account_hub_controller.dart';
import '../controllers/discovery_catalog_controller.dart';
import '../models/product_model.dart';
import '../models/review_model.dart';
import '../widgets/discovery_cart_action_button.dart';
import '../widgets/product_delivery_status_box.dart';
import '../widgets/product_detail_sections.dart';
import '../widgets/product_related_section.dart';
import '../widgets/product_variant_carousel.dart';
import '../widgets/product_variant_picker_sheet.dart';
import '../widgets/reviews_distribution_section.dart';
import '../widgets/service_detail_sections.dart';

/// Complete Product Detail screen (`CUST-07`) with 2-way variant carousel & Cart integration.
class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({
    super.key,
    required this.productId,
    this.session,
    this.locationController,
    this.cartController,
    this.catalogController,
    this.accountController,
    this.onRequireAuth,
    this.isGuest,
  });

  final String productId;
  final AppSessionController? session;
  final LocationController? locationController;
  final CartController? cartController;
  final DiscoveryCatalogController? catalogController;
  final AccountHubController? accountController;
  final VoidCallback? onRequireAuth;
  final bool? isGuest;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final GlobalKey _cartActionKey = GlobalKey();
  final GlobalKey _addToCartBtnKey = GlobalKey();
  final GlobalKey _reviewsKey = GlobalKey();
  AppSessionController? _ownedSession;
  LocationController? _ownedLocation;
  CartController? _ownedCart;

  int _selectedVariantIndex = 0;
  int _selectedQuantity = 1;
  int _carouselSyncVersion = 0;
  bool _isFavorite = false;
  int? _selectedRatingFilter;
  String? _lastLocationKey;

  AppSessionController get _session =>
      widget.session ?? (_ownedSession ??= AppSessionController());

  LocationController get _location =>
      widget.locationController ?? (_ownedLocation ??= LocationController());

  CartController get _cart =>
      widget.cartController ?? (_ownedCart ??= CartController());

  @override
  void initState() {
    super.initState();
    final active = _location.activeLocation;
    _lastLocationKey =
        '${active.cityCode}:${active.latitude}:${active.longitude}';
    _location.addListener(_onLocationChanged);
    final catalog = widget.catalogController;
    if (catalog != null && catalog.useRemoteApi) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(_loadRemoteDetailAndDelivery());
      });
    }
  }

  Future<void> _loadRemoteDetailAndDelivery() async {
    final catalog = widget.catalogController;
    if (catalog == null || !catalog.useRemoteApi) return;
    final loaded = await catalog.loadProductDetail(widget.productId);
    if (!mounted) return;
    final merchantId =
        loaded?.merchantId ??
        catalog.findProductById(widget.productId)?.merchantId;
    if (merchantId != null && merchantId.isNotEmpty) {
      final active = _location.activeLocation;
      await catalog.checkDelivery(
        merchantId,
        destLat: active.latitude,
        destLng: active.longitude,
        destCity: active.cityCode,
      );
    }
  }

  void _onLocationChanged() {
    final catalog = widget.catalogController;
    if (catalog == null || !catalog.useRemoteApi) return;
    final active = _location.activeLocation;
    final key = '${active.cityCode}:${active.latitude}:${active.longitude}';
    if (key == _lastLocationKey) return;
    _lastLocationKey = key;
    final merchantId = catalog.findProductById(widget.productId)?.merchantId;
    if (merchantId != null && merchantId.isNotEmpty) {
      unawaited(
        catalog.checkDelivery(
          merchantId,
          destLat: active.latitude,
          destLng: active.longitude,
          destCity: active.cityCode,
        ),
      );
    }
  }

  @override
  void dispose() {
    _location.removeListener(_onLocationChanged);
    _ownedSession?.dispose();
    _ownedLocation?.dispose();
    _ownedCart?.dispose();
    super.dispose();
  }

  void _selectVariantFromChip(int index) {
    setState(() {
      _selectedVariantIndex = index;
      _selectedQuantity = 1;
      _carouselSyncVersion++;
    });
  }

  void _selectVariantFromCarousel(int index) {
    if (index == _selectedVariantIndex) return;
    setState(() {
      _selectedVariantIndex = index;
      _selectedQuantity = 1;
    });
  }

  void _handleChatMerchant(ProductItemModel product) {
    if (!_session.isAuthenticated || _session.isGuest) {
      showGuestBookingGateSheet(
        context,
        title: 'Masuk untuk Menghubungi Toko',
        subtitle: 'Chat langsung dengan ${product.merchantName}',
      );
      return;
    }
    Navigator.of(context).pushNamed(
      RouteNames.chatWith(
        partnerId: product.merchantId,
        partnerName: product.merchantName,
        partnerRole: 'merchant',
        organizationId: product.merchantId,
        contextType: 'catalog_barang',
        contextId: product.id,
        contextTitle: product.title,
        contextSubtitle: 'Toko: ${product.merchantName}',
        contextRoute: RouteNames.productDetail(product.id),
        contextPrice: CurrencyFormatter.formatIdr(product.minPrice),
        contextThumb: product.primaryImageUrl,
      ),
    );
  }

  bool get _isGuestFavoriteBlocked {
    if (widget.isGuest != null) return widget.isGuest!;
    if (widget.session != null &&
        (widget.accountController != null || widget.onRequireAuth != null)) {
      return !_session.isAuthenticated || _session.isGuest;
    }
    return false;
  }

  Future<void> _handleFavoriteTap(
    ProductItemModel product,
    ProductVariantModel? selectedVariant,
  ) async {
    if (_isGuestFavoriteBlocked) {
      if (widget.onRequireAuth != null) {
        widget.onRequireAuth!.call();
      } else {
        await showGuestBookingGateSheet(
          context,
          title: 'Masuk untuk Menyimpan Favorit',
          subtitle: 'Produk: ${product.title}',
        );
      }
      return;
    }

    final account = widget.accountController;
    if (account == null) {
      setState(() => _isFavorite = !_isFavorite);
      FloatingToast.show(
        context,
        message: _isFavorite ? 'Disimpan ke Favorit' : 'Dihapus dari Favorit',
      );
      return;
    }

    final favorited = await account.toggleFavorite(
      targetType: 'PRODUCT',
      targetId: product.id,
      title: product.title,
      partnerName: product.merchantName,
      priceIdr: selectedVariant?.price ?? product.minPrice,
      rating: product.rating,
      defaultMode: 'STORE_PICKUP',
    );
    if (!mounted) return;
    if (account.favoritesError != null) {
      FloatingToast.show(
        context,
        message: account.favoritesError!,
        type: ToastType.error,
      );
      return;
    }
    FloatingToast.show(
      context,
      message: favorited ? 'Disimpan ke Favorit' : 'Dihapus dari Favorit',
    );
  }

  void _addRelatedProduct(ProductItemModel related) {
    if (related.variants.isEmpty) return;
    final variant = related.variants.firstWhere(
      (v) => v.inStock,
      orElse: () => related.variants.first,
    );
    if (!variant.inStock) return;
    _cart.addItem(
      productId: related.id,
      variantId: variant.id,
      title: related.title,
      variantName: variant.name,
      merchantId: related.merchantId,
      merchantName: related.merchantName,
      unitPrice: variant.price,
      stock: variant.stock,
      imageUrl: related.primaryImageUrl,
    );
    FloatingToast.show(
      context,
      message: '${related.title} ditambahkan ke keranjang',
      type: ToastType.success,
    );
  }

  Future<void> _openVariantPicker(
    ProductItemModel product, {
    required bool isBuyNow,
    required bool isEligible,
  }) async {
    if (!isEligible) return;
    if (isBuyNow && (!_session.isAuthenticated || _session.isGuest)) {
      await showGuestBookingGateSheet(
        context,
        title: 'Masuk untuk Melanjutkan Pembelian',
        subtitle: 'Produk: ${product.title}',
      );
      return;
    }

    final selection = await ProductVariantPickerSheet.show(
      context,
      product: product,
      initialVariantIndex: _selectedVariantIndex,
      isOutOfDeliveryRange: !isEligible,
      isBuyNow: isBuyNow,
    );
    if (selection == null || !mounted) return;

    setState(() {
      _selectedVariantIndex = selection.variantIndex;
      _carouselSyncVersion++;
    });

    _cart.addItem(
      productId: product.id,
      variantId: selection.variant.id,
      title: product.title,
      variantName: selection.variant.name,
      merchantId: product.merchantId,
      merchantName: product.merchantName,
      unitPrice: selection.variant.price,
      stock: selection.variant.stock,
      quantity: selection.quantity,
      imageUrl: product.primaryImageUrl,
    );

    if (isBuyNow) {
      Navigator.of(context).pushNamed(RouteNames.checkoutProducts);
      return;
    }

    FlyToCartOverlay.launch(
      context,
      sourceKey: _addToCartBtnKey,
      targetCartKey: _cartActionKey,
      label: product.title,
      domainId: product.domainId,
    );

    FloatingToast.show(
      context,
      message:
          '${selection.quantity}x ${product.title} (${selection.variant.name}) ditambahkan ke keranjang',
      type: ToastType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final catalog = widget.catalogController;

    return AnimatedBuilder(
      animation: Listenable.merge([
        _location,
        _cart,
        if (widget.session != null) widget.session!,
        if (widget.accountController != null) widget.accountController!,
        if (catalog != null) catalog,
      ]),
      builder: (context, _) {
        final product = catalog?.findProductById(widget.productId);

        if (product == null) {
          if (catalog?.isLoadingDetail ?? false) {
            return const FocusedPageScaffold(
              title: 'Detail Produk',
              body: Center(child: CircularProgressIndicator()),
            );
          }
          return FocusedPageScaffold(
            title: 'Detail Produk',
            body: EmptyStateView(
              title: 'Produk Tidak Ditemukan',
              message: 'Produk atau sparepart yang Anda cari tidak tersedia.',
              actionLabel: 'Kembali',
              onAction: () => Navigator.of(context).maybePop(),
            ),
          );
        }

        final safeVariantIdx = product.variants.isNotEmpty
            ? _selectedVariantIndex.clamp(0, product.variants.length - 1)
            : 0;
        final selectedVariant = product.variants.isNotEmpty
            ? product.variants[safeVariantIdx]
            : null;
        final merchant = catalog?.findMerchantById(product.merchantId);
        final reviews =
            catalog?.reviewsForProduct(product.id) ??
            const <ReviewItemModel>[];
        final summary =
            catalog?.ratingSummaryForProduct(product.id) ??
            const RatingDistributionSummary(
              average: 0,
              totalCount: 0,
              starCounts: {5: 0, 4: 0, 3: 0, 2: 0, 1: 0},
            );
        final deliveryCheck = catalog?.cachedDeliveryForMerchant(
          product.merchantId,
        );
        final active = _location.activeLocation;
        final isEligible =
            (catalog != null && catalog.useRemoteApi && deliveryCheck != null)
            ? deliveryCheck.isDeliverable
            : ProductDeliveryStatusBox.isEligible(product, _location);
        final inStock = selectedVariant?.inStock ?? product.hasStock;
        final isFavorite = _isGuestFavoriteBlocked
            ? false
            : (widget.accountController != null
                  ? widget.accountController!.isTargetFavorited(
                      product.id,
                      isService: false,
                    )
                  : _isFavorite);

        return FocusedPageScaffold(
          title: 'Detail Produk',
          subtitle: product.merchantName,
          actions: [
            IconButton(
              onPressed: () => _handleFavoriteTap(product, selectedVariant),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              tooltip: 'Favorit',
              icon: Icon(
                isFavorite
                    ? PhosphorIconsFill.heart
                    : PhosphorIconsRegular.heart,
                size: 20,
                color: isFavorite ? colors.secondary : colors.textPrimary,
              ),
            ),
            DiscoveryCartActionButton(
              cartKey: _cartActionKey,
              count: _cart.totalItemCount,
              onPressed: () => Navigator.of(context).pushNamed(RouteNames.cart),
            ),
            IconButton(
              onPressed: () => FloatingToast.show(
                context,
                message: 'Tautan produk disalin',
              ),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              tooltip: 'Bagikan',
              icon: Icon(
                PhosphorIconsRegular.shareNetwork,
                size: 20,
                color: colors.textPrimary,
              ),
            ),
          ],
          bottomBar: ProductStickyActionBar(
            isEligible: isEligible,
            inStock: inStock,
            addToCartButtonKey: _addToCartBtnKey,
            quantity: _selectedQuantity.clamp(
              1,
              (selectedVariant?.stock ?? 1) > 0
                  ? (selectedVariant?.stock ?? 1)
                  : 1,
            ),
            maxStock: selectedVariant?.stock ?? 1,
            onQuantityChanged: (q) => setState(() => _selectedQuantity = q),
            onStoreTap: merchant != null
                ? () => Navigator.of(context).pushNamed(
                      RouteNames.merchantStorefront(merchant.id),
                    )
                : null,
            onChatMerchant: () => _handleChatMerchant(product),
            onAddToCart: () => _openVariantPicker(
              product,
              isBuyNow: false,
              isEligible: isEligible,
            ),
            onBuyNow: () => _openVariantPicker(
              product,
              isBuyNow: true,
              isEligible: isEligible,
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ProductVariantCarousel(
                  product: product,
                  selectedVariantIndex: safeVariantIdx,
                  syncVersion: _carouselSyncVersion,
                  onVariantSelected: _selectVariantFromCarousel,
                ),
                const SizedBox(height: AppSpacing.lg),
                ProductSummaryCard(
                  product: product,
                  selectedVariant: selectedVariant,
                  onReviewsTap: () {
                    final ctx = _reviewsKey.currentContext;
                    if (ctx != null) {
                      Scrollable.ensureVisible(
                        ctx,
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                      );
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                ProductUnifiedTransactionCard(
                  product: product,
                  selectedVariantIndex: safeVariantIdx,
                  onVariantSelected: _selectVariantFromChip,
                  onOpenVariantPicker: () => _openVariantPicker(
                    product,
                    isBuyNow: false,
                    isEligible: isEligible,
                  ),
                  locationController: _location,
                  isCustomer: !_session.isGuest,
                  deliveryCheck: deliveryCheck,
                ),
                if (merchant != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  ProductMerchantMiniCard(
                    merchant: merchant,
                    distanceKm: DistanceCalculator.calculateKm(
                      active.latitude,
                      active.longitude,
                      merchant.latitude,
                      merchant.longitude,
                    ),
                    onTap: () => Navigator.of(context).pushNamed(
                      RouteNames.merchantStorefront(merchant.id),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                ProductVariantsAndSpecsCard(
                  product: product,
                  selectedVariantIndex: safeVariantIdx,
                  onVariantSelected: _selectVariantFromChip,
                ),
                const SizedBox(height: AppSpacing.lg),
                KeyedSubtree(
                  key: _reviewsKey,
                  child: ReviewsDistributionSection(
                    summary: summary,
                    reviews: reviews,
                    selectedRatingFilter: _selectedRatingFilter,
                    onRatingFilterChanged: (star) =>
                        setState(() => _selectedRatingFilter = star),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                ProductRelatedSection(
                  product: product,
                  locationController: _location,
                  onAddRelatedProduct: _addRelatedProduct,
                  cartTargetKey: _cartActionKey,
                  catalogController: catalog,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
