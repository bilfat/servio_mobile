import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:servio_mobile/features/product_orders/services/order_barang_api_service.dart';

/// Single product-variant line item stored in [CartController].
class CartLineItem {
  const CartLineItem({
    required this.productId,
    required this.variantId,
    required this.title,
    required this.variantName,
    required this.merchantId,
    required this.merchantName,
    required this.unitPrice,
    required this.stock,
    required this.quantity,
    this.selected = true,
    this.imageUrl,
    this.relatedServiceId,
    this.relatedServiceTitle,
  });

  final String productId;
  final String variantId;
  final String title;
  final String variantName;
  final String merchantId;
  final String merchantName;
  final int unitPrice;
  final int stock;
  final int quantity;
  final bool selected;
  final String? imageUrl;
  final String? relatedServiceId;
  final String? relatedServiceTitle;

  int get lineTotal => unitPrice * quantity;

  CartLineItem copyWith({
    String? productId,
    String? variantId,
    String? title,
    String? variantName,
    String? merchantId,
    String? merchantName,
    int? unitPrice,
    int? stock,
    int? quantity,
    bool? selected,
    String? imageUrl,
    String? relatedServiceId,
    String? relatedServiceTitle,
  }) {
    return CartLineItem(
      productId: productId ?? this.productId,
      variantId: variantId ?? this.variantId,
      title: title ?? this.title,
      variantName: variantName ?? this.variantName,
      merchantId: merchantId ?? this.merchantId,
      merchantName: merchantName ?? this.merchantName,
      unitPrice: unitPrice ?? this.unitPrice,
      stock: stock ?? this.stock,
      quantity: quantity ?? this.quantity,
      selected: selected ?? this.selected,
      imageUrl: imageUrl ?? this.imageUrl,
      relatedServiceId: relatedServiceId ?? this.relatedServiceId,
      relatedServiceTitle: relatedServiceTitle ?? this.relatedServiceTitle,
    );
  }
}

/// Merchant-grouped view of [CartLineItem] entries inside [CartController].
class CartStoreGroup {
  const CartStoreGroup({
    required this.merchantId,
    required this.merchantName,
    required this.items,
    required this.allSelected,
    required this.subtotal,
  });

  final String merchantId;
  final String merchantName;
  final List<CartLineItem> items;
  final bool allSelected;
  final int subtotal;
}

/// Manages local shopping cart state across product catalog, details, and header badge.
class CartController extends ChangeNotifier {
  CartController({
    OrderBarangApiService? apiService,
    bool Function()? canUseRemote,
  }) : _apiService = apiService,
       _canUseRemote = canUseRemote;

  final OrderBarangApiService? _apiService;
  final bool Function()? _canUseRemote;
  final List<CartLineItem> _items = <CartLineItem>[];
  final Map<String, String> _backendItemIds = <String, String>{};
  bool _isLoading = false;
  String? _syncError;
  bool _disposed = false;
  Future<void> _pendingMutation = Future<void>.value();

  Future<void> _enqueueRemoteMutation(Future<void> Function() task) {
    final next = _pendingMutation.then((_) => task(), onError: (_) => task());
    _pendingMutation = next.catchError((_) {});
    return next;
  }

  bool get hasRemoteSupport =>
      _apiService != null && (_canUseRemote?.call() ?? true);
  bool get isLoading => _isLoading;
  String? get syncError => _syncError;

  List<String> get selectedBackendItemIds => _items
      .where((item) => item.selected)
      .map((item) => _backendItemIds[_itemKey(item.productId, item.variantId)])
      .whereType<String>()
      .where((id) => id.isNotEmpty)
      .toList(growable: false);

  static String _itemKey(String productId, String variantId) =>
      '$productId|$variantId';

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Syncs cart items from `:8005` `GET /cart` when live backend mode is active.
  Future<void> syncFromRemote() async {
    if (!hasRemoteSupport) return;
    _isLoading = true;
    _syncError = null;
    _safeNotify();
    try {
      await _pendingMutation;
      final previousSelection = <String, bool>{
        for (final item in _items)
          _itemKey(item.productId, item.variantId): item.selected,
      };
      final previousImages = <String, String>{
        for (final item in _items)
          if (item.imageUrl != null && item.imageUrl!.isNotEmpty)
            _itemKey(item.productId, item.variantId): item.imageUrl!,
      };
      final remoteItems = await _apiService!.fetchCart();
      _items.clear();
      _backendItemIds.clear();
      for (final entry in remoteItems) {
        final key = _itemKey(entry.item.productId, entry.item.variantId);
        _backendItemIds[key] = entry.backendItemId;
        final resolvedImg = (entry.item.imageUrl != null &&
                entry.item.imageUrl!.isNotEmpty)
            ? entry.item.imageUrl
            : previousImages[key];
        _items.add(
          entry.item.copyWith(
            selected: previousSelection[key] ?? entry.item.selected,
            imageUrl: resolvedImg,
          ),
        );
      }
    } catch (error) {
      _syncError = error.toString();
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  List<CartLineItem> get items => UnmodifiableListView(_items);

  List<CartLineItem> get selectedItems =>
      UnmodifiableListView(_items.where((item) => item.selected));

  /// Groups cart line items by merchant while preserving insertion order.
  List<CartStoreGroup> get groupedByMerchant {
    final byMerchant = <String, List<CartLineItem>>{};
    for (final item in _items) {
      byMerchant.putIfAbsent(item.merchantId, () => <CartLineItem>[]).add(item);
    }
    return byMerchant.entries
        .map((entry) {
          final groupItems = UnmodifiableListView(entry.value);
          final allSelected = groupItems.every((item) => item.selected);
          final subtotal = groupItems
              .where((item) => item.selected)
              .fold<int>(0, (sum, item) => sum + item.lineTotal);
          return CartStoreGroup(
            merchantId: entry.key,
            merchantName: groupItems.first.merchantName,
            items: groupItems,
            allSelected: allSelected,
            subtotal: subtotal,
          );
        })
        .toList(growable: false);
  }

  bool get isAllSelected =>
      _items.isNotEmpty && _items.every((item) => item.selected);

  bool isMerchantSelected(String merchantId) {
    final merchantItems = _items.where((item) => item.merchantId == merchantId);
    if (merchantItems.isEmpty) return false;
    return merchantItems.every((item) => item.selected);
  }

  int get totalItemCount =>
      _items.fold<int>(0, (sum, item) => sum + item.quantity);

  int get selectedItemCount => _items
      .where((item) => item.selected)
      .fold<int>(0, (sum, item) => sum + item.quantity);

  int get selectedSubtotal => _items
      .where((item) => item.selected)
      .fold<int>(0, (sum, item) => sum + item.lineTotal);

  /// Adds an item or merges quantities for matching `(productId, variantId)` clamped at [stock].
  void addItem({
    required String productId,
    required String variantId,
    required String title,
    required String variantName,
    required String merchantId,
    required String merchantName,
    required int unitPrice,
    required int stock,
    int quantity = 1,
    bool selected = true,
    String? imageUrl,
    String? relatedServiceId,
    String? relatedServiceTitle,
  }) {
    if (stock <= 0 || quantity <= 0) return;

    final existingIndex = _items.indexWhere(
      (item) => item.productId == productId && item.variantId == variantId,
    );

    if (existingIndex >= 0) {
      final existing = _items[existingIndex];
      final mergedQty = (existing.quantity + quantity).clamp(1, stock);
      _items[existingIndex] = existing.copyWith(
        unitPrice: unitPrice,
        stock: stock,
        quantity: mergedQty,
        selected: selected,
        imageUrl: (imageUrl != null && imageUrl.isNotEmpty)
            ? imageUrl
            : existing.imageUrl,
        relatedServiceId: relatedServiceId ?? existing.relatedServiceId,
        relatedServiceTitle:
            relatedServiceTitle ?? existing.relatedServiceTitle,
      );
    } else {
      _items.add(
        CartLineItem(
          productId: productId,
          variantId: variantId,
          title: title,
          variantName: variantName,
          merchantId: merchantId,
          merchantName: merchantName,
          unitPrice: unitPrice,
          stock: stock,
          quantity: quantity.clamp(1, stock),
          selected: selected,
          imageUrl: imageUrl,
          relatedServiceId: relatedServiceId,
          relatedServiceTitle: relatedServiceTitle,
        ),
      );
    }
    notifyListeners();
    if (hasRemoteSupport) {
      unawaited(
        _enqueueRemoteMutation(
          () => _syncAddRemote(
            productId: productId,
            variantId: variantId,
            quantity: quantity,
            merchantId: merchantId,
          ),
        ),
      );
    }
  }

  Future<void> _syncAddRemote({
    required String productId,
    required String variantId,
    required int quantity,
    required String merchantId,
  }) async {
    final key = _itemKey(productId, variantId);
    try {
      final existingBackendId = _backendItemIds[key];
      if (existingBackendId != null && existingBackendId.isNotEmpty) {
        final current = _items.where(
          (i) => i.productId == productId && i.variantId == variantId,
        );
        if (current.isNotEmpty) {
          await _apiService!.updateCartItem(
            existingBackendId,
            current.first.quantity,
          );
          return;
        }
      }
      final added = await _apiService!.addCartItem(
        productId: productId,
        variantId: variantId,
        quantity: quantity,
        merchantOrgId: merchantId,
      );
      if (added.backendItemId.isNotEmpty) {
        _backendItemIds[key] = added.backendItemId;
      }
      _syncError = null;
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
    }
  }

  /// Updates quantity for `(productId, variantId)`; removes the line if [quantity] <= 0.
  void updateQuantity(String productId, String variantId, int quantity) {
    final index = _items.indexWhere(
      (item) => item.productId == productId && item.variantId == variantId,
    );
    if (index < 0) return;

    if (quantity <= 0) {
      _items.removeAt(index);
    } else {
      final existing = _items[index];
      _items[index] = existing.copyWith(
        quantity: quantity.clamp(1, existing.stock),
      );
    }
    notifyListeners();
    if (hasRemoteSupport) {
      unawaited(
        _enqueueRemoteMutation(
          () => _syncQuantityRemote(productId, variantId, quantity),
        ),
      );
    }
  }

  Future<void> _syncQuantityRemote(
    String productId,
    String variantId,
    int quantity,
  ) async {
    final backendId = _backendItemIds[_itemKey(productId, variantId)];
    if (backendId == null || backendId.isEmpty) return;
    try {
      if (quantity <= 0) {
        await _apiService!.removeCartItem(backendId);
        _backendItemIds.remove(_itemKey(productId, variantId));
      } else {
        await _apiService!.updateCartItem(backendId, quantity);
      }
      _syncError = null;
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
    }
  }

  /// Toggles checkout selection for `(productId, variantId)`.
  void toggleSelected(String productId, String variantId) {
    final index = _items.indexWhere(
      (item) => item.productId == productId && item.variantId == variantId,
    );
    if (index < 0) return;
    final existing = _items[index];
    _items[index] = existing.copyWith(selected: !existing.selected);
    notifyListeners();
  }

  /// Sets selection state across every item currently in the cart.
  void selectAll(bool selected) {
    var changed = false;
    for (var i = 0; i < _items.length; i++) {
      if (_items[i].selected != selected) {
        _items[i] = _items[i].copyWith(selected: selected);
        changed = true;
      }
    }
    if (changed) {
      notifyListeners();
    }
  }

  /// Sets selection state for all items belonging to [merchantId].
  void selectMerchant(String merchantId, bool selected) {
    var changed = false;
    for (var i = 0; i < _items.length; i++) {
      if (_items[i].merchantId == merchantId && _items[i].selected != selected) {
        _items[i] = _items[i].copyWith(selected: selected);
        changed = true;
      }
    }
    if (changed) {
      notifyListeners();
    }
  }

  /// Removes `(productId, variantId)` from the cart.
  void removeItem(String productId, String variantId) {
    final before = _items.length;
    _items.removeWhere(
      (item) => item.productId == productId && item.variantId == variantId,
    );
    if (_items.length != before) {
      notifyListeners();
    }
    if (hasRemoteSupport) {
      unawaited(
        _enqueueRemoteMutation(() => _syncRemoveRemote(productId, variantId)),
      );
    }
  }

  Future<void> _syncRemoveRemote(String productId, String variantId) async {
    final key = _itemKey(productId, variantId);
    final backendId = _backendItemIds.remove(key);
    if (backendId == null || backendId.isEmpty) return;
    try {
      await _apiService!.removeCartItem(backendId);
      _syncError = null;
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
    }
  }

  /// Removes only checked-out (`selected == true`) items while keeping unselected items.
  void clearCheckedOutItems() {
    final before = _items.length;
    _items.removeWhere((item) => item.selected);
    if (_items.length != before) {
      notifyListeners();
    }
  }

  /// Clears local cart and remote mapping on customer logout.
  void resetForLogout() {
    _items.clear();
    _backendItemIds.clear();
    _syncError = null;
    _isLoading = false;
    _safeNotify();
  }

  /// Clears all items in the cart.
  void clear() {
    if (_items.isEmpty) return;
    _items.clear();
    _backendItemIds.clear();
    notifyListeners();
  }
}
