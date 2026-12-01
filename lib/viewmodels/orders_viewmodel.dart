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

  void cancel(Order o) => repo.cancelOrder(o, OrderStatus.cancelled);
  void payNow(Order o) => repo.markPaid(o);

  List<AppNotification> get notifications => repo.notifications;
  int get unread => notifications.where((n) => !n.read).length;

  void markRead(AppNotification n) => repo.markNoteRead(n);
  void markAllRead() => repo.markAllNotesRead();
  void dismiss(AppNotification n) => repo.dismissNote(n);
}
