import 'package:flutter/foundation.dart';

import '../models/marketplace_models.dart';

/// Holds the in-progress Bozor cart for the signed-in user. Orders are
/// single-kitchen, so adding an item from another kitchen requires replacing
/// the current cart.
class CartController extends ChangeNotifier {
  final Map<int, CartLine> _lines = {};

  List<CartLine> get lines => List.unmodifiable(_lines.values);

  bool get isEmpty => _lines.isEmpty;

  int get totalCount =>
      _lines.values.fold(0, (sum, line) => sum + line.quantity);

  int get subtotalUzs =>
      _lines.values.fold(0, (sum, line) => sum + line.lineTotalUzs);

  int? get kitchenId {
    if (_lines.isEmpty) return null;
    return _lines.values.first.item.kitchenId;
  }

  String? get kitchenName {
    if (_lines.isEmpty) return null;
    return _lines.values.first.item.kitchenName;
  }

  bool canAdd(MenuItem item) {
    final currentKitchen = kitchenId;
    return currentKitchen == null || currentKitchen == item.kitchenId;
  }

  /// Returns false when the item belongs to a different kitchen than the cart.
  bool add(MenuItem item, {int quantity = 1}) {
    if (!canAdd(item)) return false;
    final existing = _lines[item.id];
    final maxQty = item.remainingStock;
    if (maxQty <= 0) return false;
    final next = ((existing?.quantity ?? 0) + quantity).clamp(1, maxQty);
    _lines[item.id] = CartLine(item: item, quantity: next);
    notifyListeners();
    return true;
  }

  void replaceWith(MenuItem item, {int quantity = 1}) {
    _lines.clear();
    final maxQty = item.remainingStock;
    if (maxQty <= 0) {
      notifyListeners();
      return;
    }
    _lines[item.id] = CartLine(
      item: item,
      quantity: quantity.clamp(1, maxQty),
    );
    notifyListeners();
  }

  void updateQuantity(int itemId, int quantity) {
    final line = _lines[itemId];
    if (line == null) return;
    if (quantity <= 0) {
      _lines.remove(itemId);
    } else {
      final maxQty = line.item.remainingStock;
      _lines[itemId] = line.copyWith(
        quantity: quantity.clamp(1, maxQty),
      );
    }
    notifyListeners();
  }

  void remove(int itemId) {
    if (_lines.remove(itemId) != null) notifyListeners();
  }

  void clear() {
    if (_lines.isEmpty) return;
    _lines.clear();
    notifyListeners();
  }
}
