import 'dart:math';

import '../core/base_viewmodel.dart';
import '../models/models.dart';
import '../services/app_repository.dart';

/// Cart + checkout. A cart belongs to one store at a time.
class CartViewModel extends BaseViewModel {
  CartViewModel(super.repo);

  static final pickupSlots = List.unmodifiable(
    List.generate(45, (index) {
      final totalMinutes = 7 * 60 + index * 15;
      final hour24 = totalMinutes ~/ 60;
      final minute = totalMinutes % 60;
      final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
      final period = hour24 < 12 ? 'AM' : 'PM';
      return '$hour12:${minute.toString().padLeft(2, '0')} $period';
    }),
  );

  Store? store;
  final Map<String, CartLine> _lines = {};
  String note = '';
  String pickupTime = pickupSlots.first;
  PaymentMethod _payment = PaymentMethod.gcash;

  List<CartLine> get lines => _lines.values.toList();
  bool get isEmpty => _lines.isEmpty;
  int get count => _lines.values.fold(0, (s, l) => s + l.qty);
  int get total => _lines.values.fold(0, (s, l) => s + l.total);

  List<PaymentMethod> get availableMethods => [
    if (store?.acceptsOnline ?? true) ...[
      PaymentMethod.gcash,
      PaymentMethod.maya,
    ],
    if (store?.acceptsCash ?? true) PaymentMethod.cash,
  ];

  PaymentMethod get payment =>
      availableMethods.contains(_payment) ? _payment : availableMethods.first;

  String get buttonLabel => payment.isOnline
      ? 'Pay ₱$total with ${payment.label}'
      : 'Place reservation';

  /// Returns false when the cart already holds another store's items.
  bool add(Store s, MenuItem item, {int qty = 1}) {
    if (_lines.isNotEmpty && store?.id != s.id) return false;
    store = s;
    final current = _lines[item.id]?.qty ?? 0;
    final next = min(current + qty, item.left);
    if (next <= 0) return true;
    _lines[item.id] = CartLine(item, next);
    notifyListeners();
    return true;
  }

  void startNew(Store s, MenuItem item, {int qty = 1}) {
    clear();
    add(s, item, qty: qty);
  }

  void setQty(MenuItem item, int qty) {
    if (qty <= 0) {
      remove(item);
      return;
    }
    _lines[item.id] = CartLine(item, min(qty, item.left));
    notifyListeners();
  }

  void remove(MenuItem item) {
    _lines.remove(item.id);
    if (_lines.isEmpty) store = null;
    notifyListeners();
  }

  void clear() {
    _lines.clear();
    store = null;
    note = '';
    notifyListeners();
  }

  void setPickup(String t) {
    pickupTime = t;
    notifyListeners();
  }

  void setPayment(PaymentMethod m) {
    _payment = m;
    notifyListeners();
  }

  void setNote(String v) => note = v;

  /// Drop sold-out lines and trim quantities to the portions left.
  void _syncWithStock() {
    _lines.removeWhere((_, l) => l.item.soldOut);
    for (final l in _lines.values) {
      l.qty = min(l.qty, l.item.left);
    }
    if (_lines.isEmpty) store = null;
    notifyListeners();
  }

  /// Throws [StockException], [CutoffException] or [OfflineException].
  Future<Order> placeOrder() async {
    try {
      final order = await repo.placeOrder(
        store: store!,
        lines: lines,
        pickupTime: pickupTime,
        method: payment,
        note: note,
      );
      clear();
      return order;
    } on StockException {
      _syncWithStock();
      rethrow;
    }
  }

  /// Refill the cart with the items of an earlier order.
  void reorder(Order o) {
    clear();
    final s = repo.storeById(o.storeId);
    if (s == null) return;
    for (final l in o.lines) {
      add(s, l.item, qty: l.qty);
    }
  }
}
