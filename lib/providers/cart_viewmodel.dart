import 'dart:math';

import '../core/base_viewmodel.dart';
import '../models/models.dart';
import '../services/app_repository.dart';

enum PickupPeriod { morning, afternoon, evening }

extension PickupPeriodLabel on PickupPeriod {
  String get label => switch (this) {
    PickupPeriod.morning => 'Morning',
    PickupPeriod.afternoon => 'Afternoon',
    PickupPeriod.evening => 'Evening',
  };
}

class PickupSlot {
  const PickupSlot({required this.label, required this.isAvailable});

  final String label;
  final bool isAvailable;
}

class PickupSlotSchedule {
  static const int openingHour = 7;
  static const int closingHour = 18;
  static const int intervalMinutes = 30;
  static const int prepCutoffMinutes = 30;

  static Map<PickupPeriod, List<PickupSlot>> forDate(
    DateTime date, {
    DateTime? now,
  }) {
    final currentTime = now ?? DateTime.now();
    final earliestAllowed = currentTime.add(
      const Duration(minutes: prepCutoffMinutes),
    );
    final result = <PickupPeriod, List<PickupSlot>>{
      for (final period in PickupPeriod.values) period: <PickupSlot>[],
    };

    for (
      var minutes = openingHour * 60;
      minutes <= closingHour * 60;
      minutes += intervalMinutes
    ) {
      final hour = minutes ~/ 60;
      final minute = minutes % 60;
      final slotTime = DateTime(date.year, date.month, date.day, hour, minute);
      final period = hour < 12
          ? PickupPeriod.morning
          : hour < 17
          ? PickupPeriod.afternoon
          : PickupPeriod.evening;
      final hour12 = hour % 12 == 0 ? 12 : hour % 12;
      final label =
          '$hour12:${minute.toString().padLeft(2, '0')} ${hour < 12 ? 'AM' : 'PM'}';

      result[period]!.add(
        PickupSlot(
          label: label,
          isAvailable:
              !DateTime(date.year, date.month, date.day).isBefore(
                DateTime(currentTime.year, currentTime.month, currentTime.day),
              ) &&
              (date.year != currentTime.year ||
                  date.month != currentTime.month ||
                  date.day != currentTime.day ||
                  slotTime.isAfter(earliestAllowed)),
        ),
      );
    }
    return result;
  }
}

/// Cart + checkout. A cart belongs to one store at a time.
class CartViewModel extends BaseViewModel {
  CartViewModel(super.repo) {
    pickupDate = DateTime.now();
    refreshPickupSchedule(notify: false);
  }

  Store? store;
  final Map<String, CartLine> _lines = {};
  String note = '';
  Map<PickupPeriod, List<PickupSlot>> pickupSlotsByPeriod = {};
  PickupPeriod? selectedPickupPeriod;
  String? pickupTime;
  DateTime? pickupDate;
  bool isPlacingOrder = false;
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

  bool get hasAvailablePickupSlots => pickupSlotsByPeriod.values.any(
    (slots) => slots.any((slot) => slot.isAvailable),
  );

  List<PickupSlot> slotsFor(PickupPeriod period) =>
      pickupSlotsByPeriod[period] ?? const [];

  List<PickupSlot> availableSlotsFor(PickupPeriod period) =>
      slotsFor(period).where((slot) => slot.isAvailable).toList();

  void refreshPickupSchedule({DateTime? now, bool notify = true}) {
    pickupSlotsByPeriod = PickupSlotSchedule.forDate(
      pickupDate ?? DateTime.now(),
      now: now,
    );
    final currentPeriod = selectedPickupPeriod;
    final currentSlots = currentPeriod == null
        ? const <PickupSlot>[]
        : availableSlotsFor(currentPeriod);

    if (currentSlots.isNotEmpty) {
      if (!currentSlots.any((slot) => slot.label == pickupTime)) {
        pickupTime = currentSlots.first.label;
      }
    } else {
      final nextPeriod = PickupPeriod.values.firstWhere(
        (period) => availableSlotsFor(period).isNotEmpty,
        orElse: () => PickupPeriod.morning,
      );
      if (!hasAvailablePickupSlots) {
        selectedPickupPeriod = null;
        pickupTime = null;
      } else {
        selectedPickupPeriod = nextPeriod;
        pickupTime = availableSlotsFor(nextPeriod).first.label;
      }
    }
    if (notify) notifyListeners();
  }

  void setPickupPeriod(PickupPeriod period) {
    final slots = availableSlotsFor(period);
    if (slots.isEmpty) return;
    selectedPickupPeriod = period;
    pickupTime = slots.first.label;
    notifyListeners();
  }

  void setPickupSlot(PickupSlot slot) {
    final period = selectedPickupPeriod;
    if (period == null ||
        !slot.isAvailable ||
        !slotsFor(period).any((candidate) => candidate.label == slot.label)) {
      return;
    }
    pickupTime = slot.label;
    notifyListeners();
  }

  /// Returns false when the cart already holds another store's items.
  bool add(Store s, MenuItem item, {int qty = 1, DateTime? date}) {
    if (repo.user.role != AccountRole.customer || repo.user.id == 'guest') {
      return false;
    }
    final targetDate = date ?? DateTime.now();
    final normalizedDate = DateTime(
      targetDate.year,
      targetDate.month,
      targetDate.day,
    );
    if (_lines.isNotEmpty &&
        (store?.id != s.id || !_sameDate(pickupDate, normalizedDate))) {
      return false;
    }
    store = s;
    pickupDate = normalizedDate;
    refreshPickupSchedule(notify: false);
    final current = _lines[item.id]?.qty ?? 0;
    final next = min(current + qty, item.left);
    if (next <= 0) return true;
    _lines[item.id] = CartLine(item, next);
    notifyListeners();
    return true;
  }

  void startNew(Store s, MenuItem item, {int qty = 1, DateTime? date}) {
    clear();
    add(s, item, qty: qty, date: date);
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
    pickupTime = null;
    pickupDate = null;
    selectedPickupPeriod = null;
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
    if (isPlacingOrder) throw StateError('Your order is already being placed.');
    final selectedPickupTime = pickupTime;
    if (selectedPickupTime == null) {
      throw StateError('Select an available pickup time.');
    }
    isPlacingOrder = true;
    notifyListeners();
    try {
      final order = await repo.placeOrder(
        store: store!,
        lines: lines,
        pickupTime: selectedPickupTime,
        pickupDate: pickupDate ?? DateTime.now(),
        method: payment,
        note: note,
      );
      clear();
      return order;
    } on StockException {
      _syncWithStock();
      rethrow;
    } finally {
      isPlacingOrder = false;
      notifyListeners();
    }
  }

  /// Refill the cart with the items of an earlier order.
  void reorder(Order o) {
    clear();
    final s = repo.storeById(o.storeId);
    if (s == null) return;
    for (final l in o.lines) {
      add(s, l.item, qty: l.qty, date: o.pickupDate);
    }
  }
}

bool _sameDate(DateTime? a, DateTime b) =>
    a != null && a.year == b.year && a.month == b.month && a.day == b.day;
