import 'dart:collection';

import 'package:flutter/foundation.dart';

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
  final List<CartLineItem> _items = <CartLineItem>[];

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
          relatedServiceId: relatedServiceId,
          relatedServiceTitle: relatedServiceTitle,
        ),
      );
    }
    notifyListeners();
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
  }

  /// Removes only checked-out (`selected == true`) items while keeping unselected items.
  void clearCheckedOutItems() {
    final before = _items.length;
    _items.removeWhere((item) => item.selected);
    if (_items.length != before) {
      notifyListeners();
    }
  }

  /// Clears all items in the cart.
  void clear() {
    if (_items.isEmpty) return;
    _items.clear();
    notifyListeners();
  }
}
