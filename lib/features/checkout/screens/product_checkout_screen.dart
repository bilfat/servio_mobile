import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/state/cart_controller.dart';
import '../../../core/state/location_controller.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../location/models/saved_address.dart';
import '../../location/widgets/location_picker_sheet.dart';
import '../../product_orders/controllers/product_checkout_builder.dart';
import '../../product_orders/controllers/product_order_controller.dart';
import '../../product_orders/models/product_order_enums.dart';
import '../../product_orders/services/order_barang_json_mappers.dart';
import '../widgets/checkout_address_card.dart';
import '../widgets/checkout_breakdown_card.dart';
import '../widgets/checkout_merchant_card.dart';
import '../widgets/payment_channel_selector_sheet.dart';

typedef _ResolvedAddress = ({
  String recipientName,
  String recipientPhone,
  String addressStreet,
  String cityLabel,
});

/// Multi-Merchant Product Checkout screen (`CUST-17`, `/checkout/products`).
class ProductCheckoutScreen extends StatefulWidget {
  const ProductCheckoutScreen({
    super.key,
    this.cartController,
    this.locationController,
    this.session,
    this.productOrderController,
    this.selectedItemKeys,
  });

  final CartController? cartController;
  final LocationController? locationController;
  final AppSessionController? session;
  final ProductOrderController? productOrderController;
  final String? selectedItemKeys;

  @override
  State<ProductCheckoutScreen> createState() => _ProductCheckoutScreenState();
}

class _ProductCheckoutScreenState extends State<ProductCheckoutScreen> {
  CartController? _ownedCart;
  LocationController? _ownedLocation;
  AppSessionController? _ownedSession;
  ProductOrderController? _ownedOrderController;

  final Map<String, DeliveryCourierOption> _courierByMerchant = {};
  final Map<String, TextEditingController> _merchantNoteControllers = {};
  final List<TextEditingController> _retiredNoteControllers = [];

  ProductPaymentChannel _selectedChannel = ProductPaymentChannel.qris;
  String? _recipientNameOverride;
  String? _recipientPhoneOverride;
  String? _addressStreetOverride;
  String? _lastLocationSignature;
  String? _quoteError;
  bool _isRetryingQuote = false;
  bool _isSubmitting = false;
  CheckoutQuoteDto? _remoteQuote;

  CartController get _cart =>
      widget.cartController ?? (_ownedCart ??= CartController());

  LocationController get _location =>
      widget.locationController ?? (_ownedLocation ??= LocationController());

  AppSessionController get _session =>
      widget.session ?? (_ownedSession ??= AppSessionController());

  ProductOrderController get _orderController =>
      widget.productOrderController ??
      (_ownedOrderController ??= ProductOrderController());

  @override
  void initState() {
    super.initState();
    _lastLocationSignature = _currentLocationSignature();
    _cart.addListener(_syncMerchantControllers);
    _location.addListener(_handleLocationChange);
    _syncMerchantControllers();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _orderController.hasRemoteSupport) {
        unawaited(_fetchRemoteQuote());
      }
    });
  }

  @override
  void dispose() {
    _cart.removeListener(_syncMerchantControllers);
    _location.removeListener(_handleLocationChange);
    for (final controller in _merchantNoteControllers.values) {
      controller.dispose();
    }
    _merchantNoteControllers.clear();
    for (final controller in _retiredNoteControllers) {
      controller.dispose();
    }
    _retiredNoteControllers.clear();
    _ownedCart?.dispose();
    _ownedLocation?.dispose();
    _ownedSession?.dispose();
    _ownedOrderController?.dispose();
    super.dispose();
  }

  String _currentLocationSignature() {
    final active = _location.activeLocation;
    return '${active.selectedAddressId ?? ''}|${active.cityCode}|${active.label}';
  }

  void _handleLocationChange() {
    final nextSig = _currentLocationSignature();
    if (nextSig != _lastLocationSignature) {
      _lastLocationSignature = nextSig;
      _recipientNameOverride = null;
      _recipientPhoneOverride = null;
      _addressStreetOverride = null;
    }
  }

  List<CartStoreGroup> _selectedGroups() {
    return _cart.groupedByMerchant
        .map((group) {
          final selected = group.items
              .where((item) => item.selected)
              .toList(growable: false);
          if (selected.isEmpty) return null;
          return CartStoreGroup(
            merchantId: group.merchantId,
            merchantName: group.merchantName,
            items: selected,
            allSelected: true,
            subtotal: selected.fold<int>(0, (sum, i) => sum + i.lineTotal),
          );
        })
        .whereType<CartStoreGroup>()
        .toList(growable: false);
  }

  void _syncMerchantControllers() {
    final activeMerchantIds = _cart.selectedItems
        .map((item) => item.merchantId)
        .toSet();

    final staleIds = _merchantNoteControllers.keys
        .where((id) => !activeMerchantIds.contains(id))
        .toList(growable: false);
    for (final id in staleIds) {
      final removed = _merchantNoteControllers.remove(id);
      if (removed != null) {
        _retiredNoteControllers.add(removed);
      }
      _courierByMerchant.remove(id);
    }
    if (staleIds.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final controller in _retiredNoteControllers) {
          controller.dispose();
        }
        _retiredNoteControllers.clear();
      });
    }

    for (final id in activeMerchantIds) {
      _merchantNoteControllers.putIfAbsent(id, TextEditingController.new);
      _courierByMerchant.putIfAbsent(
        id,
        () => DeliveryCourierOption.merchantDelivery,
      );
    }
  }

  SavedAddress? _findSelectedAddress() {
    final selectedId = _location.activeLocation.selectedAddressId;
    if (selectedId == null) return null;
    for (final address in _location.savedAddresses) {
      if (address.id == selectedId) return address;
    }
    return null;
  }

  _ResolvedAddress _resolveShippingAddress() {
    final active = _location.activeLocation;
    final saved = _findSelectedAddress();
    final user = _session.currentUser;

    final defaultName = (saved?.recipientName.trim().isNotEmpty ?? false)
        ? saved!.recipientName
        : (user?.name.trim().isNotEmpty ?? false)
        ? user!.name
        : 'Pelanggan SERVIO';
    final defaultPhone = (saved?.phone.trim().isNotEmpty ?? false)
        ? saved!.phone
        : (user?.phone.trim().isNotEmpty ?? false)
        ? user!.phone
        : '081234567890';
    final defaultStreet = saved != null ? saved.fullAddress : active.label;
    final cityLabel = saved != null ? saved.shortLabel : active.label;

    return (
      recipientName: _recipientNameOverride ?? defaultName,
      recipientPhone: _recipientPhoneOverride ?? defaultPhone,
      addressStreet: _addressStreetOverride ?? defaultStreet,
      cityLabel: cityLabel,
    );
  }

  Future<void> _openPaymentChannelPicker() async {
    final picked = await PaymentChannelSelectorSheet.show(
      context,
      selected: _selectedChannel,
    );
    if (picked != null && mounted) {
      setState(() => _selectedChannel = picked);
    }
  }

  Future<void> _openRecipientEditor(_ResolvedAddress resolved) async {
    final edited = await CheckoutAddressCard.showRecipientEditor(
      context,
      recipientName: resolved.recipientName,
      recipientPhone: resolved.recipientPhone,
      addressStreet: resolved.addressStreet,
      initialAddress: _findSelectedAddress(),
    );
    if (edited != null && mounted) {
      if (edited.saveToAddressBook && edited.updatedAddress != null) {
        _location.addAddress(edited.updatedAddress!);
      }
      setState(() {
        _recipientNameOverride = edited.recipientName;
        _recipientPhoneOverride = edited.recipientPhone;
        _addressStreetOverride = edited.addressStreet;
        _quoteError = null;
      });
    }
  }

  String? _resolveRemoteAddressId() {
    final selectedId = _location.activeLocation.selectedAddressId;
    if (selectedId != null && selectedId.trim().isNotEmpty) {
      return selectedId.trim();
    }
    if (_location.savedAddresses.isNotEmpty) {
      return _location.savedAddresses.first.id;
    }
    return null;
  }

  Future<void> _fetchRemoteQuote() async {
    final addressId = _resolveRemoteAddressId();
    if (addressId == null || !_orderController.hasRemoteSupport) return;
    try {
      final notes = <String, String>{
        for (final entry in _merchantNoteControllers.entries)
          if (entry.value.text.trim().isNotEmpty)
            entry.key: entry.value.text.trim(),
      };
      final itemIds = _cart.selectedBackendItemIds;
      final quote = await _orderController.quoteCheckoutRemote(
        addressId: addressId,
        cartItemIds: itemIds.isEmpty ? null : itemIds,
        merchantNotes: notes,
      );
      if (!mounted) return;
      setState(() {
        _remoteQuote = quote;
        _quoteError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _quoteError = 'Gagal mengambil kuotasi ongkir: $error';
      });
    }
  }

  Future<void> _retryShippingQuote() async {
    setState(() {
      _isRetryingQuote = true;
      _quoteError = null;
    });
    if (_orderController.hasRemoteSupport) {
      await _fetchRemoteQuote();
      if (!mounted) return;
      setState(() => _isRetryingQuote = false);
      if (_quoteError == null) {
        FloatingToast.show(
          context,
          message: 'Kuotasi ongkir & stok toko berhasil diperbarui.',
          type: ToastType.success,
        );
      }
      return;
    }
    Future<void>.delayed(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      setState(() => _isRetryingQuote = false);
      FloatingToast.show(
        context,
        message: 'Kuotasi ongkir & stok toko berhasil diperbarui.',
        type: ToastType.success,
      );
    });
  }

  Future<void> _submitCheckout(_ResolvedAddress address) async {
    if (_isSubmitting) return;
    if (_quoteError != null) {
      FloatingToast.show(
        context,
        message: _quoteError!,
        type: ToastType.error,
      );
      return;
    }
    final notes = <String, String>{
      for (final entry in _merchantNoteControllers.entries)
        entry.key: entry.value.text,
    };
    final active = _location.activeLocation;

    if (!_orderController.hasRemoteSupport) {
      final checkout = _orderController.createCheckoutFromCart(
        cartController: _cart,
        recipientName: address.recipientName,
        recipientPhone: address.recipientPhone,
        addressStreet: address.addressStreet,
        cityLabel: address.cityLabel,
        customerLatitude: active.latitude,
        customerLongitude: active.longitude,
        paymentChannel: _selectedChannel,
        courierByMerchant: Map<String, DeliveryCourierOption>.of(
          _courierByMerchant,
        ),
        merchantNotes: notes,
      );
      if (checkout == null) {
        FloatingToast.show(
          context,
          message: 'Lengkapi alamat pengiriman dan pilih minimal satu produk.',
          type: ToastType.warning,
        );
        return;
      }
      Navigator.of(
        context,
      ).pushReplacementNamed(RouteNames.productPayment(checkout.id));
      return;
    }

    final addressId = _resolveRemoteAddressId();
    if (addressId == null) {
      FloatingToast.show(
        context,
        message: 'Tambahkan atau pilih alamat pengiriman tersimpan terlebih dahulu.',
        type: ToastType.warning,
      );
      return;
    }
    setState(() => _isSubmitting = true);
    final checkout = await _orderController.createCheckoutRemote(
      cartController: _cart,
      addressId: addressId,
      recipientName: address.recipientName,
      recipientPhone: address.recipientPhone,
      addressStreet: address.addressStreet,
      cityLabel: address.cityLabel,
      customerLatitude: active.latitude,
      customerLongitude: active.longitude,
      paymentChannel: _selectedChannel,
      courierByMerchant: Map<String, DeliveryCourierOption>.of(
        _courierByMerchant,
      ),
      merchantNotes: notes,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (checkout == null) {
      FloatingToast.show(
        context,
        message: _orderController.syncError ?? 'Checkout gagal diproses.',
        type: ToastType.error,
      );
      return;
    }
    Navigator.of(
      context,
    ).pushReplacementNamed(RouteNames.productPayment(checkout.id));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_cart, _location, _session]),
      builder: (context, _) {
        _syncMerchantControllers();
        final groups = _selectedGroups();

        if (groups.isEmpty) {
          return FocusedPageScaffold(
            title: 'Checkout Produk',
            body: EmptyStateView(
              icon: PhosphorIconsRegular.shoppingBag,
              title: 'Belum Ada Item Dipilih',
              message:
                  'Pilih minimal satu sparepart atau produk di keranjang untuk melanjutkan checkout.',
              actionLabel: 'Kembali ke Keranjang',
              onAction: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                } else {
                  Navigator.of(context).pushReplacementNamed(RouteNames.cart);
                }
              },
            ),
          );
        }

        final activeLoc = _location.activeLocation;
        final address = _resolveShippingAddress();
        final itemsSubtotal =
            _remoteQuote?.itemsSubtotalIdr ??
            groups.fold<int>(0, (sum, g) => sum + g.subtotal);
        final shippingTotal =
            _remoteQuote?.shippingFeeIdr ??
            groups.fold<int>(0, (sum, g) {
              final courier =
                  _courierByMerchant[g.merchantId] ??
                  DeliveryCourierOption.merchantDelivery;
              final quote = ProductCheckoutBuilder.computeMerchantShippingQuote(
                merchantId: g.merchantId,
                courier: courier,
                customerLatitude: activeLoc.latitude,
                customerLongitude: activeLoc.longitude,
              );
              return sum + quote.shippingFee;
            });
        final serviceFee =
            _remoteQuote?.customerServiceFeeIdr ??
            ProductCheckoutBuilder.customerServiceFee;
        final gatewayFee = _selectedChannel.gatewayFee;
        final tax =
            _remoteQuote?.customerTaxIdr ??
            ProductCheckoutBuilder.taxForServiceFee(serviceFee);
        final grandTotal = _remoteQuote != null
            ? (_remoteQuote!.totalAmountIdr + gatewayFee)
            : (itemsSubtotal + shippingTotal + serviceFee + gatewayFee + tax);

        return FocusedPageScaffold(
          title: 'Checkout Produk',
          subtitle: '${groups.length} toko · ${_cart.selectedItemCount} item',
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              CheckoutAddressCard(
                recipientName: address.recipientName,
                recipientPhone: address.recipientPhone,
                addressStreet: address.addressStreet,
                cityLabel: address.cityLabel,
                isGpsActive: _location.isGpsActive,
                onChangeLocation: () => LocationPickerSheet.show(
                  context,
                  locationController: _location,
                  isCustomer: true,
                ),
                onEditRecipient: () => _openRecipientEditor(address),
                onManageAddresses: () =>
                    Navigator.of(context).pushNamed(RouteNames.profileAddresses),
              ),
              if (_quoteError != null) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  key: const ValueKey('checkout_quote_error_banner'),
                  padding: AppSpacing.cardPadding,
                  decoration: BoxDecoration(
                    color: context.servioColors.errorSubtle,
                    borderRadius: AppRadius.cardAll,
                    border: Border.all(color: context.servioColors.error),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _quoteError!,
                        style: context.servioText.bodySecondary.copyWith(
                          color: context.servioColors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ServioButton.outline(
                        label: 'Coba Hitung Ulang Ongkir',
                        icon: PhosphorIconsRegular.arrowsClockwise,
                        isLoading: _isRetryingQuote,
                        onPressed: _retryShippingQuote,
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  key: const ValueKey('checkout_quote_diagnostic_btn'),
                  onPressed: () {
                    setState(() {
                      _quoteError = _quoteError == null
                          ? 'Simulasi kendala kuotasi ongkir: Jarak toko atau stok item berubah. Hitung ulang ongkir sebelum bayar.'
                          : null;
                    });
                  },
                  icon: const Icon(PhosphorIconsRegular.arrowsClockwise, size: 16),
                  label: Text(
                    _quoteError == null
                        ? 'Cek Ulang Ongkir / Kendala Kuotasi'
                        : 'Pulihkan Kuotasi Normal',
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              for (var i = 0; i < groups.length; i++) ...[
                if (i > 0) const SizedBox(height: AppSpacing.md),
                CheckoutMerchantCard(
                  group: groups[i],
                  selectedCourier:
                      _courierByMerchant[groups[i].merchantId] ??
                      DeliveryCourierOption.merchantDelivery,
                  customerLatitude: activeLoc.latitude,
                  customerLongitude: activeLoc.longitude,
                  onSelectCourier: (option) {
                    setState(() {
                      _courierByMerchant[groups[i].merchantId] = option;
                    });
                  },
                  noteController:
                      _merchantNoteControllers[groups[i].merchantId]!,
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              CheckoutPaymentChannelCard(
                selectedChannel: _selectedChannel,
                onTap: _openPaymentChannelPicker,
              ),
              const SizedBox(height: AppSpacing.md),
              CheckoutBreakdownCard(
                itemsSubtotal: itemsSubtotal,
                shippingTotal: shippingTotal,
                serviceFee: serviceFee,
                gatewayFee: gatewayFee,
                tax: tax,
                grandTotal: grandTotal,
              ),
            ],
          ),
          bottomBar: CheckoutStickyPayBar(
            grandTotal: grandTotal,
            onPay: () => _submitCheckout(address),
          ),
        );
      },
    );
  }
}
