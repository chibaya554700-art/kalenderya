import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/base_viewmodel.dart';
import '../models/models.dart';
import '../services/cloudinary_service.dart';

/// Seller dashboard, daily menu, incoming orders, store settings.
class SellerViewModel extends BaseViewModel {
  SellerViewModel(super.repo);

  DateTime menuDate = DateTime.now();

  Store? get store {
    final id = repo.user.storeId;
    return id == null ? null : repo.storeById(id);
  }

  List<MenuItem> get items =>
      store == null ? [] : repo.itemsOnDate(store!.id, menuDate);

  List<Order> get orders =>
      repo.orders.where((o) => o.storeId == store?.id).toList();

  // ---- dashboard numbers
  int get newCount =>
      orders.where((o) => o.status == OrderStatus.pending).length;
  int get totalPortions =>
      items.where((i) => i.isAvailable).fold(0, (s, i) => s + i.stockLimit);
  int get reservedPortions => items
      .where((i) => i.isAvailable)
      .fold(0, (s, i) => s + (i.stockLimit - i.stockRemaining));
  double get reservedPct =>
      totalPortions == 0 ? 0 : reservedPortions / totalPortions;
  int get paidOnline => orders
      .where(
        (o) =>
            o.paid &&
            o.paymentMethod.isOnline &&
            o.status != OrderStatus.cancelled &&
            o.status != OrderStatus.declined,
      )
      .length;

  List<Order> get pending =>
      orders.where((o) => o.status == OrderStatus.pending).toList();

  /// 0 New, 1 Preparing, 2 Ready, 3 Done
  List<Order> ordersForTab(int tab) => orders.where((o) {
    switch (tab) {
      case 0:
        return o.status == OrderStatus.pending;
      case 1:
        return o.status == OrderStatus.confirmed ||
            o.status == OrderStatus.preparing;
      case 2:
        return o.status == OrderStatus.ready;
      default:
        return o.status == OrderStatus.completed ||
            o.status == OrderStatus.cancelled ||
            o.status == OrderStatus.declined;
    }
  }).toList();

  Order? orderById(String id) => repo.orderById(id);

  MenuItem? itemById(String id) {
    for (final i in items) {
      if (i.id == id) return i;
    }
    return null;
  }

  // ---- store
  void toggleOpen(bool v) {
    final currentStore = store;
    if (currentStore == null) return;
    currentStore.isOpen = v;
    if (v) currentStore.isActive = true;
    repo.storeChanged();
  }

  void setCutoff(TimeOfDay t) {
    store?.cutoff = t;
    repo.storeChanged();
  }

  void saveStore({
    required String name,
    required String location,
    required bool cash,
    required bool online,
  }) {
    final s = store;
    if (s == null) return;
    s.name = name.trim();
    s.pickupLocation = location.trim();
    s.acceptsCash = cash;
    s.acceptsOnline = online;
    repo.storeChanged();
  }

  /// Uploads the store profile photo to Cloudinary and saves its URL in Firestore.
  Future<void> saveStorePhoto(XFile photo) async {
    final s = store;
    if (s == null) return;

    final photoUrl = await CloudinaryService().uploadImage(photo);
    await repo.saveStorePhoto(s.id, photoUrl);
  }

  void deactivate() {
    final s = store;
    if (s != null) repo.deactivateStore(s.id);
  }

  // ---- menu
  void copyYesterday() {
    final s = store;
    if (s != null) repo.copyMenuForDate(s.id, menuDate);
  }

  Future<bool> copyPreviousDayMenu() async {
    final s = store;
    if (s == null) return false;
    return repo.copyMenuForDate(s.id, menuDate);
  }

  void setMenuDate(DateTime date) {
    final next = DateTime(date.year, date.month, date.day);
    if (menuDate.year == next.year &&
        menuDate.month == next.month &&
        menuDate.day == next.day) {
      return;
    }
    menuDate = next;
    notifyListeners();
  }

  /// Change the daily limit; remaining portions follow the same difference.
  void setPortions(MenuItem item, int n) {
    if (n < 0) return;
    final diff = n - item.stockLimit;
    item.stockLimit = n;
    item.stockRemaining = (item.stockRemaining + diff).clamp(0, n);
    repo.itemChanged(item);
  }

  void setAvailable(MenuItem item, bool v) {
    item.isAvailable = v;
    repo.itemChanged(item);
  }

  Future<void> saveItem({
    MenuItem? existing,
    required String name,
    required int price,
    required String description,
    required int portions,
    required bool available,
    XFile? photo,
    bool removePhoto = false,
  }) async {
    final s = store;
    if (s == null) return;

    String? photoData = existing?.photoData;
    if (removePhoto) photoData = null;
    if (photo != null) {
      final encoded = base64Encode(await photo.readAsBytes());
      if (encoded.length > 700000) {
        throw ArgumentError('That photo is too large. Pick a smaller one.');
      }
      photoData = encoded;
    }

    if (existing != null) {
      final diff = portions - existing.stockLimit;
      existing
        ..name = name
        ..price = price
        ..description = description
        ..stockLimit = portions
        ..stockRemaining = (existing.stockRemaining + diff).clamp(0, portions)
        ..isAvailable = available
        ..photoData = photoData;
      repo.itemChanged(existing);
    } else {
      final normalizedName = name.trim().toLowerCase();
      String? replacesItemId;
      for (final item in repo.menuForStore(s.id)) {
        if (item.menuDate == null &&
            item.name.trim().toLowerCase() == normalizedName) {
          replacesItemId = item.id;
          break;
        }
      }
      await repo.saveItem(
        MenuItem(
          id: repo.nextItemId(s.id),
          storeId: s.id,
          name: name,
          price: price,
          description: description,
          stockLimit: portions,
          stockRemaining: portions,
          isAvailable: available,
          photoData: photoData,
          menuDate: DateTime(menuDate.year, menuDate.month, menuDate.day),
          replacesItemId: replacesItemId,
        ),
      );
    }
  }

  void deleteItem(MenuItem item) => repo.deleteItem(item);

  // ---- orders
  void accept(Order o) => repo.acceptOrder(o);
  void decline(Order o) => repo.declineOrder(o);
  void markPaid(Order o) => repo.markPaid(o);

  void advance(Order o) {
    repo.advanceOrder(o);
  }
}
