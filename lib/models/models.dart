import 'package:flutter/material.dart';

enum AccountRole { customer, seller }

enum PaymentMethod { gcash, maya, cash }

enum OrderStatus {
  pending,
  confirmed,
  preparing,
  ready,
  completed,
  cancelled,
  declined,
}

extension PaymentMethodX on PaymentMethod {
  String get label => switch (this) {
    PaymentMethod.gcash => 'GCash',
    PaymentMethod.maya => 'Maya',
    PaymentMethod.cash => 'Cash on pickup',
  };
  String get shortLabel => this == PaymentMethod.cash ? 'Cash' : label;
  bool get isOnline => this != PaymentMethod.cash;
}

extension OrderStatusX on OrderStatus {
  String get label => switch (this) {
    OrderStatus.pending => 'Pending',
    OrderStatus.confirmed => 'Confirmed',
    OrderStatus.preparing => 'Preparing',
    OrderStatus.ready => 'Ready for pickup',
    OrderStatus.completed => 'Completed',
    OrderStatus.cancelled => 'Cancelled',
    OrderStatus.declined => 'Declined',
  };

  /// Pending, Confirmed, Preparing, Ready
  bool get isActive => index <= OrderStatus.ready.index;
}

String formatTime(TimeOfDay t) {
  final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
  final m = t.minute.toString().padLeft(2, '0');
  return '$h:$m ${t.period == DayPeriod.am ? 'AM' : 'PM'}';
}

String formatPickupDate(DateTime? date, {DateTime? today}) {
  final value = date ?? today ?? DateTime.now();
  final current = today ?? DateTime.now();
  if (value.year == current.year &&
      value.month == current.month &&
      value.day == current.day) {
    return 'today';
  }
  const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${weekdays[value.weekday - 1]}, ${months[value.month - 1]} ${value.day}';
}

class AppUser {
  AppUser({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
    this.role = AccountRole.customer,
    this.storeId,
  });

  final String id;
  String name;
  String phone;
  String email;
  final AccountRole role;
  String? storeId;

  bool get hasStore => storeId != null;
}

class Store {
  Store({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.category,
    required this.description,
    required this.pickupLocation,
    required this.cutoff,
    this.isOpen = true,
    this.isActive = true,
    this.acceptsCash = true,
    this.acceptsOnline = true,
    this.reportCount = 0,
    this.photoBase64,
    this.photoUrl,
  });

  final String id;
  final String ownerId;
  String name;
  String category;
  String description;
  String pickupLocation;
  TimeOfDay cutoff;
  bool isOpen;
  bool isActive;
  bool acceptsCash;
  bool acceptsOnline;
  int reportCount;
  String? photoBase64;
  String? photoUrl;

  String get cutoffLabel => formatTime(cutoff);
}

class MenuItem {
  MenuItem({
    required this.id,
    required this.storeId,
    required this.name,
    required this.price,
    this.description = '',
    required this.stockLimit,
    required this.stockRemaining,
    this.isAvailable = true,
    this.photoData,
    this.menuDate,
    this.replacesItemId,
  });

  final String id;
  final String storeId;
  String name;
  int price;
  String description;
  int stockLimit;
  int stockRemaining;
  bool isAvailable;

  /// Photo stored as a base64 string (no Firebase Storage needed).
  String? photoData;

  /// Local calendar day this menu entry belongs to. Legacy entries without a
  /// date remain available every day until a dated entry overrides them.
  DateTime? menuDate;

  /// Stable identity of an undated menu entry replaced by this dated copy.
  String? replacesItemId;

  int get left => isAvailable ? stockRemaining : 0;
  bool get soldOut => left <= 0;
}

class CartLine {
  CartLine(this.item, this.qty);

  final MenuItem item;
  int qty;

  int get total => item.price * qty;
}

class Order {
  Order({
    required this.id,
    required this.orderNumber,
    required this.storeId,
    required this.storeName,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.lines,
    required this.pickupTime,
    required this.paymentMethod,
    DateTime? pickupDate,
    this.note = '',
    this.paid = false,
    this.status = OrderStatus.pending,
  }) : pickupDate = DateTime(
         (pickupDate ?? DateTime.now()).year,
         (pickupDate ?? DateTime.now()).month,
         (pickupDate ?? DateTime.now()).day,
       );

  final String id;
  final String orderNumber;
  final String storeId;
  final String storeName;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final List<CartLine> lines;
  final String pickupTime;
  final PaymentMethod paymentMethod;
  final DateTime pickupDate;
  final String note;
  bool paid;
  OrderStatus status;

  int get total => lines.fold(0, (sum, l) => sum + l.total);
  int get itemCount => lines.fold(0, (sum, l) => sum + l.qty);
  String get itemsSummary =>
      lines.map((l) => '${l.qty}× ${l.item.name}').join(', ');
}

class OrderRating {
  const OrderRating({
    required this.orderId,
    required this.storeId,
    required this.subjectType,
    required this.subjectId,
    required this.rating,
  });

  final String orderId;
  final String storeId;
  final String subjectType;
  final String subjectId;
  final int rating;
}

class RatingSummary {
  const RatingSummary({required this.average, required this.count});

  final double average;
  final int count;
}

class AppNotification {
  AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.icon,
    required this.ago,
    this.orderId,
    this.read = false,
  });

  final String id;
  final String title;
  final String body;
  final IconData icon;
  final String ago;
  final String? orderId;
  bool read;
}
