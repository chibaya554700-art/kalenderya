import '../core/base_viewmodel.dart';
import '../models/models.dart';

/// Customer orders, order tracking and notifications.
class OrdersViewModel extends BaseViewModel {
  OrdersViewModel(super.repo);

  List<Order> get mine =>
      repo.orders.where((o) => o.customerId == repo.user.id).toList();

  List<Order> get active => mine.where((o) => o.status.isActive).toList();
  List<Order> get history => mine.where((o) => !o.status.isActive).toList();
  Order? get activeOrder => active.isEmpty ? null : active.first;

  Order? byId(String id) => repo.orderById(id);

  Future<bool> cancel(Order o) => repo.cancelOrder(o);
  void payNow(Order o) => repo.markPaid(o);

  bool hasRating(Order order, String subjectType, String subjectId) =>
      repo.hasOrderRating(order.id, subjectType, subjectId);

  Future<void> submitRatings(
    Order order, {
    required int storeRating,
    required Map<String, int> itemRatings,
  }) =>
      repo.submitOrderRatings(
        order: order,
        storeRating: storeRating,
        itemRatings: itemRatings,
      );

  List<AppNotification> get notifications => repo.notifications;
  int get unread => notifications.where((n) => !n.read).length;

  void markRead(AppNotification n) => repo.markNoteRead(n);
  void markAllRead() => repo.markAllNotesRead();
  void dismiss(AppNotification n) => repo.dismissNote(n);
  Future<void> clearAllNotifications() => repo.clearAllNotifications();
}
