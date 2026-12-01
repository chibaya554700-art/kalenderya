import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/models.dart';

class StockException implements Exception {
  final List<String> names;
  StockException(this.names);
  @override
  String toString() => 'StockException: ${names.join(', ')}';
}

class CutoffException implements Exception {
  final String message;
  CutoffException([this.message = 'Ordering for this menu is closed.']);
  @override
  String toString() => 'CutoffException: $message';
}

class OfflineException implements Exception {
  final String message;
  OfflineException([this.message = 'No internet connection.']);
  @override
  String toString() => 'OfflineException: $message';
}

class AuthenticationRequiredException implements Exception {
  @override
  String toString() => 'Sign in before placing an order.';
}

class Report {
  final String id;
  final String storeId;
  final String reporterId;
  final String reason;
  final String details;
  final DateTime createdAt;

  Report({
    required this.id,
    required this.storeId,
    required this.reporterId,
    required this.reason,
    required this.details,
    required this.createdAt,
  });
}

class AppRepository extends ChangeNotifier {
  AppRepository._();
  static final AppRepository instance = AppRepository._();

  bool isOffline = false;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _storesSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _ownedStoresSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _menuItemsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _customerOrdersSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sellerOrdersSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _notificationsSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _profileSub;
  StreamSubscription<User?>? _authSub;
  final Map<String, Store> _storeCache = {};
  final Map<String, Order> _orderCache = {};
  String? _sellerOrderStoreId;
  String? firebaseDataError;

  Future<void> initialize() async {
    _stores = [];
    _menuItems = {};
    _orders = [];
    _notifications = [];
    _storesSub ??= _db
        .collection('stores')
        .where('isActive', isEqualTo: true)
        .snapshots()
        .listen((snapshot) {
          final activeIds = snapshot.docs.map((doc) => doc.id).toSet();
          _storeCache
            ..removeWhere(
              (id, store) => store.isActive && !activeIds.contains(id),
            )
            ..addEntries(
              snapshot.docs.map(
                (doc) => MapEntry(doc.id, _storeFromData(doc.id, doc.data())),
              ),
            );
          _publishStores();
        }, onError: _onFirestoreError);
    _menuItemsSub ??= _db.collection('menuItems').snapshots().listen((
      snapshot,
    ) {
      _menuItems
        ..clear()
        ..addAll(_groupMenuItems(snapshot.docs));
      notifyListeners();
    }, onError: _onFirestoreError);
    _authSub ??= _auth.authStateChanges().listen(
      _watchUser,
      onError: _onFirestoreError,
    );
  }

  void _persist(Future<void> write) {
    unawaited(
      write.catchError((Object error) {
        firebaseDataError = error.toString();
        debugPrint('Firestore write failed: $error');
        notifyListeners();
      }),
    );
  }

  void _saveNotification(AppNotification notification, {String? userId}) {
    final uid = userId ?? currentUser.id;
    if (uid == 'guest') return;
    _persist(
      _db
          .collection('users')
          .doc(uid)
          .collection('notifications')
          .doc(notification.id)
          .set(_notificationData(notification)),
    );
  }

  void _onFirestoreError(Object error) {
    firebaseDataError = error.toString();
    debugPrint('Firestore listener failed: $error');
    notifyListeners();
  }

  void _watchUser(User? account) {
    _profileSub?.cancel();
    _ownedStoresSub?.cancel();
    _customerOrdersSub?.cancel();
    _sellerOrdersSub?.cancel();
    _notificationsSub?.cancel();
    _sellerOrderStoreId = null;
    _orderCache.clear();
    _orders = [];
    _notifications = [];
    if (account == null) {
      _orders = [];
      currentUser = AppUser(id: 'guest', name: 'Guest', phone: '', email: '');
      notifyListeners();
      return;
    }

    _ownedStoresSub = _db
        .collection('stores')
        .where('ownerId', isEqualTo: account.uid)
        .snapshots()
        .listen((snapshot) {
          for (final doc in snapshot.docs) {
            _storeCache[doc.id] = _storeFromData(doc.id, doc.data());
          }
          _publishStores();
        }, onError: _onFirestoreError);

    _profileSub = _db.collection('users').doc(account.uid).snapshots().listen((
      snapshot,
    ) {
      final data = snapshot.data() ?? <String, dynamic>{};
      currentUser = AppUser(
        id: account.uid,
        name:
            (data['name'] as String?) ??
            account.displayName ??
            account.email?.split('@').first ??
            'User',
        phone: (data['phone'] as String?) ?? account.phoneNumber ?? '',
        email: (data['email'] as String?) ?? account.email ?? '',
        storeId: data['storeId'] as String?,
      );
      _watchSellerOrders(currentUser.storeId);
      notifyListeners();
    }, onError: _onFirestoreError);

    _customerOrdersSub = _db
        .collection('orders')
        .where('customerId', isEqualTo: account.uid)
        .snapshots()
        .listen(
          (snapshot) => _replaceOrders('customer', snapshot.docs),
          onError: _onFirestoreError,
        );
    _notificationsSub = _db
        .collection('users')
        .doc(account.uid)
        .collection('notifications')
        .snapshots()
        .listen((snapshot) {
          _notifications = snapshot.docs
              .map((doc) => _notificationFromData(doc.id, doc.data()))
              .toList();
          notifyListeners();
        }, onError: _onFirestoreError);
  }

  void _watchSellerOrders(String? storeId) {
    if (storeId == _sellerOrderStoreId) return;
    _sellerOrdersSub?.cancel();
    _sellerOrderStoreId = storeId;
    if (storeId == null) return;
    _sellerOrdersSub = _db
        .collection('orders')
        .where('storeId', isEqualTo: storeId)
        .snapshots()
        .listen(
          (snapshot) => _replaceOrders('seller', snapshot.docs),
          onError: _onFirestoreError,
        );
  }

  void _replaceOrders(
    String source,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final ids = docs.map((doc) => doc.id).toSet();
    if (source == 'customer') {
      _orderCache.removeWhere(
        (id, order) => order.customerId == currentUser.id && !ids.contains(id),
      );
    } else {
      _orderCache.removeWhere(
        (id, order) =>
            order.storeId == _sellerOrderStoreId && !ids.contains(id),
      );
    }
    for (final doc in docs) {
      _orderCache[doc.id] = _orderFromData(doc.id, doc.data());
    }
    _orders = _orderCache.values.toList();
    notifyListeners();
  }

  void _publishStores() {
    _stores = _storeCache.values.toList();
    notifyListeners();
  }

  Map<String, List<MenuItem>> _groupMenuItems(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final grouped = <String, List<MenuItem>>{};
    for (final doc in docs) {
      final item = _menuItemFromData(doc.id, doc.data());
      grouped.putIfAbsent(item.storeId, () => []).add(item);
    }
    return grouped;
  }

  AppUser get user => currentUser;
  bool get online => !isOffline;

  Future<String?> signIn(String email, String password) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final account = credential.user;
      if (account == null) return 'Firebase did not return an account.';
      currentUser = AppUser(
        id: account.uid,
        name: account.displayName ?? email.split('@').first,
        phone: account.phoneNumber ?? '',
        email: account.email ?? email,
      );
      final profile = await _db.collection('users').doc(account.uid).get();
      if (profile.exists) {
        final data = profile.data()!;
        currentUser
          ..name = data['name'] as String? ?? currentUser.name
          ..phone = data['phone'] as String? ?? currentUser.phone
          ..storeId = data['storeId'] as String?;
      }
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return _authErrorMessage(e);
    } catch (e) {
      return 'Unable to sign in. Check your connection and try again.';
    }
  }

  Future<String?> signUp(
    String name,
    String phone,
    String email,
    String password,
  ) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final account = credential.user;
      if (account == null) return 'Firebase did not return an account.';
      await account.updateDisplayName(name);
      currentUser = AppUser(
        id: account.uid,
        name: name,
        phone: phone,
        email: account.email ?? email,
      );
      await _db.collection('users').doc(account.uid).set({
        'name': name,
        'phone': phone,
        'email': account.email ?? email,
        'storeId': null,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return _authErrorMessage(e);
    } catch (e) {
      return 'Unable to create your account. Check your connection and try again.';
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
    currentUser = AppUser(id: 'guest', name: 'Guest', phone: '', email: '');
    notifyListeners();
  }

  String _authErrorMessage(FirebaseAuthException error) {
    switch (error.code) {
      case 'email-already-in-use':
        return 'An account already exists for this email.';
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'weak-password':
        return 'Choose a stronger password.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email or password is incorrect.';
      case 'network-request-failed':
        return 'Could not reach Firebase. Check your internet connection.';
      case 'operation-not-allowed':
        return 'Email and password sign-in is not enabled in Firebase Authentication.';
      default:
        return error.message ??
            'Firebase Authentication could not complete the request.';
    }
  }

  List<MenuItem> itemsOf(String storeId, {int dayOffset = 0}) =>
      menuForStore(storeId);

  int portionsLeft(String storeId) =>
      itemsOf(storeId).fold(0, (total, item) => total + item.left);

  Order? orderById(String id) {
    for (final order in _orders) {
      if (order.id == id) return order;
    }
    return null;
  }

  Future<Order> placeOrder({
    required Store store,
    required List<CartLine> lines,
    required String pickupTime,
    required PaymentMethod method,
    required String note,
  }) async {
    final order = placeReservation(
      store: store,
      lines: lines,
      pickupTime: pickupTime,
      paymentMethod: method,
      note: note,
    );
    final batchLines = order.lines;
    try {
      await _db.runTransaction((transaction) async {
        final refs = batchLines
            .map((line) => _db.collection('menuItems').doc(line.item.id))
            .toList();
        final snapshots = <DocumentSnapshot<Map<String, dynamic>>>[];
        for (final ref in refs) {
          snapshots.add(await transaction.get(ref));
        }
        for (var i = 0; i < batchLines.length; i++) {
          final data = snapshots[i].data();
          final stock = data?['stockRemaining'] as int? ?? 0;
          if (!snapshots[i].exists || stock < batchLines[i].qty) {
            throw StockException([batchLines[i].item.name]);
          }
        }
        for (var i = 0; i < batchLines.length; i++) {
          transaction.update(refs[i], {
            'stockRemaining':
                (snapshots[i].data()!['stockRemaining'] as int) -
                batchLines[i].qty,
            'lastOrderId': order.id,
          });
        }
        transaction.set(
          _db.collection('orders').doc(order.id),
          _orderData(order),
        );
      });
      final notification = _notifications.firstWhere(
        (item) => item.orderId == order.id,
      );
      _saveNotification(notification);
      notifyListeners();
      return order;
    } catch (_) {
      for (final line in batchLines) {
        line.item.stockRemaining += line.qty;
      }
      _orders.removeWhere((item) => item.id == order.id);
      _notifications.removeWhere((item) => item.orderId == order.id);
      notifyListeners();
      rethrow;
    }
  }

  void markPaid(Order order) => markOrderPaid(order);
  void markNoteRead(AppNotification notification) =>
      markNotificationRead(notification.id);
  void markAllNotesRead() => markAllNotificationsRead();
  void dismissNote(AppNotification notification) =>
      dismissNotification(notification.id);

  void storeChanged() {
    final store = storeById(currentUser.storeId ?? '');
    if (store != null) {
      _persist(_db.collection('stores').doc(store.id).set(_storeData(store)));
    }
    notifyListeners();
  }

  void itemChanged([MenuItem? item]) {
    if (item != null) {
      _persist(
        _db.collection('menuItems').doc(item.id).set(_menuItemData(item)),
      );
    }
    notifyListeners();
  }

  void copyYesterday(String storeId) {
    copyYesterdayMenu(storeId);
    for (final item in itemsOf(storeId)) {
      _persist(
        _db.collection('menuItems').doc(item.id).set(_menuItemData(item)),
      );
    }
    notifyListeners();
  }

  String nextItemId(String storeId) =>
      'item_${DateTime.now().microsecondsSinceEpoch}';

  void saveItem(MenuItem item) {
    _menuItems.putIfAbsent(item.storeId, () => []).add(item);
    _persist(_db.collection('menuItems').doc(item.id).set(_menuItemData(item)));
    notifyListeners();
  }

  void deleteItem(MenuItem item) {
    deleteMenuItem(item.storeId, item.id);
    _persist(_db.collection('menuItems').doc(item.id).delete());
    notifyListeners();
  }

  void updateStatus(Order order, OrderStatus status) {
    order.status = status;
    _persist(_db.collection('orders').doc(order.id).set(_orderData(order)));
    notifyListeners();
  }

  void _persistOrderAndStock(Order order) {
    final batch = _db.batch();
    batch.set(_db.collection('orders').doc(order.id), _orderData(order));
    for (final line in order.lines) {
      batch.set(_db.collection('menuItems').doc(line.item.id), {
        ..._menuItemData(line.item, includeUpdatedAt: false),
        'lastOrderId': order.id,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    _persist(batch.commit());
  }

  // Mock User
  AppUser currentUser = AppUser(
    id: 'u1',
    name: 'Ana Reyes',
    phone: '0917 XXX XXXX',
    email: 'you@email.com',
    storeId: 's1',
  );

  // Mock Stores
  List<Store> _stores = [
    Store(
      id: 's1',
      ownerId: 'u1',
      name: "Aling Nena's Karenderya",
      category: 'Ulam',
      description: 'Ulam, rice meals',
      pickupLocation: 'Near the public market',
      cutoff: const TimeOfDay(hour: 10, minute: 30),
      isOpen: true,
      isActive: true,
      acceptsCash: true,
      acceptsOnline: true,
    ),
    Store(
      id: 's2',
      ownerId: 'u2',
      name: 'Kusina ni Mang Jun',
      category: 'Silog',
      description: 'Silog, merienda',
      pickupLocation: 'Corner Rizal St.',
      cutoff: const TimeOfDay(hour: 9, minute: 45),
      isOpen: true,
      isActive: true,
      acceptsCash: true,
      acceptsOnline: false,
    ),
    Store(
      id: 's3',
      ownerId: 'u3',
      name: 'Tindahan ni Ate Lyn',
      category: 'Ulam',
      description: 'Ulam, pancit',
      pickupLocation: 'Beside Elementary School',
      cutoff: const TimeOfDay(hour: 11, minute: 0),
      isOpen: true,
      isActive: true,
      acceptsCash: true,
      acceptsOnline: true,
    ),
    Store(
      id: 's4',
      ownerId: 'u4',
      name: 'Lutong Bahay ni Bebang',
      category: 'Ulam',
      description: 'Ulam, soup',
      pickupLocation: 'Mabini Ave.',
      cutoff: const TimeOfDay(hour: 9, minute: 15),
      isOpen: false,
      isActive: true,
      acceptsCash: true,
      acceptsOnline: true,
    ),
  ];

  // Menu items per store
  Map<String, List<MenuItem>> _menuItems = {
    's1': [
      MenuItem(
        id: 'i1',
        storeId: 's1',
        name: 'Chicken Adobo',
        price: 65,
        description: 'Chicken simmered in soy sauce, vinegar, and garlic. Served with a share of the sauce.',
        stockLimit: 20,
        stockRemaining: 8,
        isAvailable: true,
      ),
      MenuItem(
        id: 'i2',
        storeId: 's1',
        name: 'Pinakbet',
        price: 45,
        description: 'Mixed native vegetables sautéed in shrimp paste.',
        stockLimit: 15,
        stockRemaining: 4,
        isAvailable: true,
      ),
      MenuItem(
        id: 'i3',
        storeId: 's1',
        name: 'Plain Rice',
        price: 15,
        description: 'Steamed fragrant white rice.',
        stockLimit: 40,
        stockRemaining: 30,
        isAvailable: true,
      ),
      MenuItem(
        id: 'i4',
        storeId: 's1',
        name: 'Sinigang na Baboy',
        price: 80,
        description: 'Pork in sour tamarind soup with kangkong and radish.',
        stockLimit: 15,
        stockRemaining: 0,
        isAvailable: true,
      ),
    ],
    's2': [
      MenuItem(
        id: 'i21',
        storeId: 's2',
        name: 'Tapsilog',
        price: 75,
        description: 'Beef tapa, sinangag, and sunny-side egg.',
        stockLimit: 20,
        stockRemaining: 4,
        isAvailable: true,
      ),
      MenuItem(
        id: 'i22',
        storeId: 's2',
        name: 'Tocilog',
        price: 70,
        description: 'Sweet cured pork with sinangag and egg.',
        stockLimit: 20,
        stockRemaining: 6,
        isAvailable: true,
      ),
    ],
    's3': [
      MenuItem(
        id: 'i31',
        storeId: 's3',
        name: 'Pancit Bihon',
        price: 50,
        description: 'Stir-fried rice noodles with veggies and pork.',
        stockLimit: 25,
        stockRemaining: 20,
        isAvailable: true,
      ),
      MenuItem(
        id: 'i32',
        storeId: 's3',
        name: 'Menudo',
        price: 70,
        description: 'Pork stew with carrots and potatoes.',
        stockLimit: 20,
        stockRemaining: 12,
        isAvailable: true,
      ),
    ],
    's4': [
      MenuItem(
        id: 'i41',
        storeId: 's4',
        name: 'Bulalo',
        price: 120,
        description: 'Beef shank soup.',
        stockLimit: 10,
        stockRemaining: 0,
        isAvailable: true,
      ),
    ],
  };

  // Mock Orders
  late List<Order> _orders = [
    Order(
      id: 'o-0142',
      orderNumber: 'K-0142',
      storeId: 's1',
      storeName: "Aling Nena's Karenderya",
      customerId: 'u1',
      customerName: 'Ana Reyes',
      customerPhone: '0917 XXX XXXX',
      lines: [
        CartLine(_menuItems['s1']![0], 2), // 2x Chicken Adobo @ 65 = 130
        CartLine(_menuItems['s1']![1], 1), // 1x Pinakbet @ 45 = 45
        CartLine(_menuItems['s1']![2], 2), // 2x Plain Rice @ 15 = 30
      ],
      pickupTime: '11:30 AM',
      paymentMethod: PaymentMethod.gcash,
      paid: true,
      status: OrderStatus.preparing,
    ),
    Order(
      id: 'o-0143',
      orderNumber: 'K-0143',
      storeId: 's1',
      storeName: "Aling Nena's Karenderya",
      customerId: 'u5',
      customerName: 'Ben C.',
      customerPhone: '0918 XXX XXXX',
      lines: [
        CartLine(_menuItems['s1']![3], 1), // 1x Sinigang na Baboy = 80
        CartLine(_menuItems['s1']![2], 1), // 1x Plain Rice = 15
      ],
      pickupTime: '11:45 AM',
      paymentMethod: PaymentMethod.cash,
      paid: false,
      status: OrderStatus.pending,
    ),
    Order(
      id: 'o-0144',
      orderNumber: 'K-0144',
      storeId: 's1',
      storeName: "Aling Nena's Karenderya",
      customerId: 'u6',
      customerName: 'Cora L.',
      customerPhone: '0919 XXX XXXX',
      lines: [CartLine(_menuItems['s1']![0], 2)],
      pickupTime: '12:00 PM',
      paymentMethod: PaymentMethod.gcash,
      paid: true,
      status: OrderStatus.confirmed,
    ),
    Order(
      id: 'o-0145',
      orderNumber: 'K-0145',
      storeId: 's1',
      storeName: "Aling Nena's Karenderya",
      customerId: 'u7',
      customerName: 'Dan M.',
      customerPhone: '0920 XXX XXXX',
      lines: [CartLine(_menuItems['s1']![0], 2)],
      pickupTime: '12:00 PM',
      paymentMethod: PaymentMethod.cash,
      paid: false,
      status: OrderStatus.pending,
    ),
    Order(
      id: 'o-0139',
      orderNumber: 'K-0139',
      storeId: 's2',
      storeName: 'Kusina ni Mang Jun',
      customerId: 'u1',
      customerName: 'Ana Reyes',
      customerPhone: '0917 XXX XXXX',
      lines: [CartLine(_menuItems['s2']![0], 1)],
      pickupTime: '9:30 AM',
      paymentMethod: PaymentMethod.cash,
      paid: false,
      status: OrderStatus.completed,
    ),
  ];

  // Mock Notifications
  List<AppNotification> _notifications = [
    AppNotification(
      id: 'n1',
      title: 'Your order is being prepared',
      body: '#K-0142 is now being cooked. Pickup at 11:30 AM.',
      icon: Icons.soup_kitchen_outlined,
      ago: '2 min ago',
      orderId: 'o-0142',
      read: false,
    ),
    AppNotification(
      id: 'n2',
      title: 'Order accepted',
      body: "Aling Nena's Karenderya accepted #K-0142.",
      icon: Icons.storefront_outlined,
      ago: '25 min ago',
      orderId: 'o-0142',
      read: false,
    ),
    AppNotification(
      id: 'n3',
      title: 'Payment confirmed',
      body: '₱205 paid with GCash for #K-0142.',
      icon: Icons.check_circle_outline,
      ago: '29 min ago',
      orderId: 'o-0142',
      read: true,
    ),
    AppNotification(
      id: 'n4',
      title: 'Order sent',
      body: 'Waiting for confirmation.',
      icon: Icons.send_outlined,
      ago: '30 min ago',
      orderId: 'o-0142',
      read: true,
    ),
  ];

  final List<Report> _reports = [];

  // Getters
  List<Store> get stores => List.unmodifiable(_stores.where((s) => s.isActive));
  List<Order> get orders => List.unmodifiable(_orders);
  List<AppNotification> get notifications => List.unmodifiable(_notifications);

  Store? storeById(String id) {
    try {
      return _stores.firstWhere((s) => s.id == id);
    } catch (_) {
      return null;
    }
  }

  List<MenuItem> menuForStore(String storeId) {
    return _menuItems[storeId] ?? [];
  }

  MenuItem? itemById(String storeId, String itemId) {
    final list = _menuItems[storeId] ?? [];
    try {
      return list.firstWhere((i) => i.id == itemId);
    } catch (_) {
      return null;
    }
  }

  // Stock check and single-step reservation
  Order placeReservation({
    required Store store,
    required List<CartLine> lines,
    required String pickupTime,
    required PaymentMethod paymentMethod,
    required String note,
  }) {
    if (_auth.currentUser == null) {
      throw AuthenticationRequiredException();
    }
    if (isOffline) {
      throw OfflineException('No internet connection.');
    }

    if (!store.isOpen) {
      throw CutoffException(
        'Ordering for this menu is closed. Try another day.',
      );
    }

    // Check stock for all items
    final outOfStock = <String>[];
    for (final line in lines) {
      final currentItem = itemById(store.id, line.item.id);
      if (currentItem == null || currentItem.stockRemaining < line.qty) {
        outOfStock.add(line.item.name);
      }
    }

    if (outOfStock.isNotEmpty) {
      throw StockException(outOfStock);
    }

    // Atomic stock reduction
    for (final line in lines) {
      final currentItem = itemById(store.id, line.item.id);
      if (currentItem != null) {
        currentItem.stockRemaining -= line.qty;
      }
    }

    // Create Order
    final orderNumSuffix = (140 + _orders.length + Random().nextInt(50));
    final orderNum = 'K-0$orderNumSuffix';
    final orderId = _db.collection('orders').doc().id;

    final order = Order(
      id: orderId,
      orderNumber: orderNum,
      storeId: store.id,
      storeName: store.name,
      customerId: currentUser.id,
      customerName: currentUser.name,
      customerPhone: currentUser.phone,
      lines: lines.map((l) => CartLine(l.item, l.qty)).toList(),
      pickupTime: pickupTime,
      paymentMethod: paymentMethod,
      note: note,
      paid: false,
      status: OrderStatus.pending,
    );

    _orders.insert(0, order);

    // Send order-sent notification
    _notifications.insert(
      0,
      AppNotification(
        id: 'n_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Order sent',
        body: 'Waiting for confirmation from ${store.name}.',
        icon: Icons.send_outlined,
        ago: 'Just now',
        orderId: order.id,
        read: false,
      ),
    );
    _saveNotification(_notifications.first, userId: order.customerId);

    return order;
  }

  // Cancel order (returns portions to stock)
  void cancelOrder(Order order, [OrderStatus status = OrderStatus.cancelled]) {
    if (order.status == OrderStatus.cancelled ||
        order.status == OrderStatus.declined) {
      return;
    }
    // Return portions to stock
    for (final line in order.lines) {
      final currentItem = itemById(order.storeId, line.item.id);
      if (currentItem != null) {
        currentItem.stockRemaining += line.qty;
      }
    }
    order.status = status;

    _notifications.insert(
      0,
      AppNotification(
        id: 'n_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Order cancelled',
        body:
            'Order #${order.orderNumber} was cancelled. Portions returned to stock.',
        icon: Icons.cancel_outlined,
        ago: 'Just now',
        orderId: order.id,
        read: false,
      ),
    );
    _persistOrderAndStock(order);
    _saveNotification(_notifications.first, userId: order.customerId);
    notifyListeners();
  }

  // Decline order by seller (returns portions to stock)
  void declineOrder(Order order) {
    if (order.status == OrderStatus.cancelled ||
        order.status == OrderStatus.declined) {
      return;
    }
    // Return portions to stock
    for (final line in order.lines) {
      final currentItem = itemById(order.storeId, line.item.id);
      if (currentItem != null) {
        currentItem.stockRemaining += line.qty;
      }
    }
    order.status = OrderStatus.declined;

    _notifications.insert(
      0,
      AppNotification(
        id: 'n_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Order declined',
        body:
            'Your order #${order.orderNumber} was declined by ${order.storeName}.',
        icon: Icons.cancel_outlined,
        ago: 'Just now',
        orderId: order.id,
        read: false,
      ),
    );
    _persistOrderAndStock(order);
    _saveNotification(_notifications.first, userId: order.customerId);
    notifyListeners();
  }

  // Accept order
  void acceptOrder(Order order) {
    order.status = OrderStatus.confirmed;
    _notifications.insert(
      0,
      AppNotification(
        id: 'n_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Order accepted',
        body: '${order.storeName} accepted #${order.orderNumber}.',
        icon: Icons.storefront_outlined,
        ago: 'Just now',
        orderId: order.id,
        read: false,
      ),
    );
    _persist(_db.collection('orders').doc(order.id).set(_orderData(order)));
    _saveNotification(_notifications.first, userId: order.customerId);
    notifyListeners();
  }

  // Advance order status
  void advanceOrder(Order order) {
    if (order.status == OrderStatus.confirmed) {
      order.status = OrderStatus.preparing;
      _notifications.insert(
        0,
        AppNotification(
          id: 'n_${DateTime.now().millisecondsSinceEpoch}',
          title: 'Your order is being prepared',
          body: '#${order.orderNumber} is now being cooked.',
          icon: Icons.soup_kitchen_outlined,
          ago: 'Just now',
          orderId: order.id,
          read: false,
        ),
      );
    } else if (order.status == OrderStatus.preparing) {
      order.status = OrderStatus.ready;
      _notifications.insert(
        0,
        AppNotification(
          id: 'n_${DateTime.now().millisecondsSinceEpoch}',
          title: 'Ready for pickup',
          body: '#${order.orderNumber} is ready! Collect at the counter.',
          icon: Icons.check_circle_outline,
          ago: 'Just now',
          orderId: order.id,
          read: false,
        ),
      );
    } else if (order.status == OrderStatus.ready) {
      order.status = OrderStatus.completed;
    }
    _persist(_db.collection('orders').doc(order.id).set(_orderData(order)));
    if (_notifications.isNotEmpty && _notifications.first.orderId == order.id) {
      _saveNotification(_notifications.first, userId: order.customerId);
    }
    notifyListeners();
  }

  void markOrderPaid(Order order) {
    order.paid = true;
    _notifications.insert(
      0,
      AppNotification(
        id: 'n_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Payment confirmed',
        body: '₱${order.total} paid for #${order.orderNumber}.',
        icon: Icons.check_circle_outline,
        ago: 'Just now',
        orderId: order.id,
        read: false,
      ),
    );
    _persist(_db.collection('orders').doc(order.id).set(_orderData(order)));
    _saveNotification(_notifications.first, userId: order.customerId);
    notifyListeners();
  }

  // Store Management
  Store createStore({
    required String name,
    required String category,
    required String location,
    required String description,
    required bool acceptsCash,
    required bool acceptsOnline,
  }) {
    final newId = 's_${DateTime.now().millisecondsSinceEpoch}';
    final store = Store(
      id: newId,
      ownerId: currentUser.id,
      name: name,
      category: category,
      description: description,
      pickupLocation: location,
      cutoff: const TimeOfDay(hour: 10, minute: 30),
      isOpen: true,
      isActive: true,
      acceptsCash: acceptsCash,
      acceptsOnline: acceptsOnline,
    );
    _stores.insert(0, store);
    currentUser.storeId = newId;
    _menuItems[newId] = [
      MenuItem(
        id: 'i_${newId}_1',
        storeId: newId,
        name: 'Special Ulam',
        price: 60,
        description: 'Special dish of the day',
        stockLimit: 20,
        stockRemaining: 20,
        isAvailable: true,
      ),
    ];
    final batch = _db.batch();
    batch.set(_db.collection('stores').doc(newId), _storeData(store));
    batch.set(
      _db.collection('menuItems').doc(_menuItems[newId]!.first.id),
      _menuItemData(_menuItems[newId]!.first),
    );
    batch.set(_db.collection('users').doc(currentUser.id), {
      'name': currentUser.name,
      'phone': currentUser.phone,
      'email': currentUser.email,
      'storeId': newId,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    _persist(batch.commit());
    notifyListeners();
    return store;
  }

  void updateStore({
    required String storeId,
    required String name,
    required String location,
    required bool acceptsCash,
    required bool acceptsOnline,
  }) {
    final store = storeById(storeId);
    if (store != null) {
      store.name = name;
      store.pickupLocation = location;
      store.acceptsCash = acceptsCash;
      store.acceptsOnline = acceptsOnline;
      _persist(_db.collection('stores').doc(store.id).set(_storeData(store)));
      notifyListeners();
    }
  }

  void toggleStoreOpen(String storeId, bool isOpen) {
    final store = storeById(storeId);
    if (store != null) {
      store.isOpen = isOpen;
      _persist(_db.collection('stores').doc(store.id).set(_storeData(store)));
      notifyListeners();
    }
  }

  void setStoreCutoff(String storeId, TimeOfDay cutoff) {
    final store = storeById(storeId);
    if (store != null) {
      store.cutoff = cutoff;
      _persist(_db.collection('stores').doc(store.id).set(_storeData(store)));
      notifyListeners();
    }
  }

  void deactivateStore(String storeId) {
    final store = storeById(storeId);
    if (store != null) {
      store.isActive = false;
      store.isOpen = false;
      if (currentUser.storeId == storeId) {
        currentUser.storeId = null;
        _persist(
          _db.collection('users').doc(currentUser.id).set({
            'storeId': null,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true)),
        );
      }
      _persist(_db.collection('stores').doc(store.id).set(_storeData(store)));
      notifyListeners();
    }
  }

  // Item Management
  void saveMenuItem({
    MenuItem? existing,
    required String storeId,
    required String name,
    required int price,
    required String description,
    required int portions,
    required bool available,
  }) {
    final list = _menuItems.putIfAbsent(storeId, () => []);
    if (existing != null) {
      existing.name = name;
      existing.price = price;
      existing.description = description;
      existing.stockLimit = portions;
      existing.stockRemaining = portions;
      existing.isAvailable = available;
      _persist(
        _db
            .collection('menuItems')
            .doc(existing.id)
            .set(_menuItemData(existing)),
      );
    } else {
      final newItem = MenuItem(
        id: 'item_${DateTime.now().millisecondsSinceEpoch}',
        storeId: storeId,
        name: name,
        price: price,
        description: description,
        stockLimit: portions,
        stockRemaining: portions,
        isAvailable: available,
      );
      list.add(newItem);
      _persist(
        _db.collection('menuItems').doc(newItem.id).set(_menuItemData(newItem)),
      );
    }
    notifyListeners();
  }

  void deleteMenuItem(String storeId, String itemId) {
    final list = _menuItems[storeId];
    if (list != null) {
      list.removeWhere((i) => i.id == itemId);
      _persist(_db.collection('menuItems').doc(itemId).delete());
      notifyListeners();
    }
  }

  void copyYesterdayMenu(String storeId) {
    final list = _menuItems[storeId];
    if (list != null) {
      for (final item in list) {
        item.stockRemaining = item.stockLimit;
        item.isAvailable = true;
        _persist(
          _db.collection('menuItems').doc(item.id).set(_menuItemData(item)),
        );
      }
      notifyListeners();
    }
  }

  void reportStore({
    required String storeId,
    required String reason,
    required String details,
  }) {
    _reports.add(
      Report(
        id: 'rep_${DateTime.now().millisecondsSinceEpoch}',
        storeId: storeId,
        reporterId: currentUser.id,
        reason: reason,
        details: details,
        createdAt: DateTime.now(),
      ),
    );
    final report = _reports.last;
    final reportRef = _db.collection('reports').doc(report.id);
    final batch = _db.batch()
      ..set(reportRef, {
        'storeId': report.storeId,
        'reporterId': report.reporterId,
        'reason': report.reason,
        'details': report.details,
        'createdAt': Timestamp.fromDate(report.createdAt),
      });
    final store = storeById(storeId);
    if (store != null) {
      store.reportCount++;
      batch.update(_db.collection('stores').doc(store.id), {
        'reportCount': FieldValue.increment(1),
        'lastReportId': report.id,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    _persist(batch.commit());
    notifyListeners();
  }

  void markNotificationRead(String id) {
    try {
      final n = _notifications.firstWhere((e) => e.id == id);
      n.read = true;
      _persist(
        _db
            .collection('users')
            .doc(currentUser.id)
            .collection('notifications')
            .doc(id)
            .update({'read': true}),
      );
      notifyListeners();
    } catch (_) {}
  }

  void markAllNotificationsRead() {
    for (final n in _notifications) {
      n.read = true;
      _persist(
        _db
            .collection('users')
            .doc(currentUser.id)
            .collection('notifications')
            .doc(n.id)
            .update({'read': true}),
      );
    }
    notifyListeners();
  }

  void dismissNotification(String id) {
    _notifications.removeWhere((e) => e.id == id);
    _persist(
      _db
          .collection('users')
          .doc(currentUser.id)
          .collection('notifications')
          .doc(id)
          .delete(),
    );
    notifyListeners();
  }

  void updateProfile({required String name, required String phone}) {
    currentUser.name = name;
    currentUser.phone = phone;
    if (_auth.currentUser != null) {
      _persist(
        _db.collection('users').doc(currentUser.id).set({
          'name': name,
          'phone': phone,
          'email': currentUser.email,
          'storeId': currentUser.storeId,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true)),
      );
      _persist(_auth.currentUser!.updateDisplayName(name));
    }
    notifyListeners();
  }
}

Map<String, dynamic> _storeData(Store store) => {
  'ownerId': store.ownerId,
  'name': store.name,
  'category': store.category,
  'description': store.description,
  'pickupLocation': store.pickupLocation,
  'cutoffHour': store.cutoff.hour,
  'cutoffMinute': store.cutoff.minute,
  'isOpen': store.isOpen,
  'isActive': store.isActive,
  'acceptsCash': store.acceptsCash,
  'acceptsOnline': store.acceptsOnline,
  'reportCount': store.reportCount,
  'updatedAt': FieldValue.serverTimestamp(),
};

Store _storeFromData(String id, Map<String, dynamic> data) => Store(
  id: id,
  ownerId: data['ownerId'] as String? ?? '',
  name: data['name'] as String? ?? '',
  category: data['category'] as String? ?? 'Ulam',
  description: data['description'] as String? ?? '',
  pickupLocation: data['pickupLocation'] as String? ?? '',
  cutoff: TimeOfDay(
    hour: data['cutoffHour'] as int? ?? 10,
    minute: data['cutoffMinute'] as int? ?? 30,
  ),
  isOpen: data['isOpen'] as bool? ?? true,
  isActive: data['isActive'] as bool? ?? true,
  acceptsCash: data['acceptsCash'] as bool? ?? true,
  acceptsOnline: data['acceptsOnline'] as bool? ?? true,
  reportCount: data['reportCount'] as int? ?? 0,
);

Map<String, dynamic> _menuItemData(
  MenuItem item, {
  bool includeUpdatedAt = true,
}) => {
  'id': item.id,
  'storeId': item.storeId,
  'name': item.name,
  'price': item.price,
  'description': item.description,
  'stockLimit': item.stockLimit,
  'stockRemaining': item.stockRemaining,
  'isAvailable': item.isAvailable,
  if (includeUpdatedAt) 'updatedAt': FieldValue.serverTimestamp(),
};

MenuItem _menuItemFromData(String id, Map<String, dynamic> data) => MenuItem(
  id: id,
  storeId: data['storeId'] as String? ?? '',
  name: data['name'] as String? ?? '',
  price: data['price'] as int? ?? 0,
  description: data['description'] as String? ?? '',
  stockLimit: data['stockLimit'] as int? ?? 0,
  stockRemaining: data['stockRemaining'] as int? ?? 0,
  isAvailable: data['isAvailable'] as bool? ?? true,
);

Map<String, dynamic> _orderData(Order order) => {
  'orderNumber': order.orderNumber,
  'storeId': order.storeId,
  'storeName': order.storeName,
  'customerId': order.customerId,
  'customerName': order.customerName,
  'customerPhone': order.customerPhone,
  'lines': {
    for (final line in order.lines)
      line.item.id: {
        'item': _menuItemData(line.item, includeUpdatedAt: false),
        'qty': line.qty,
      },
  },
  'pickupTime': order.pickupTime,
  'paymentMethod': order.paymentMethod.name,
  'note': order.note,
  'paid': order.paid,
  'status': order.status.name,
  'updatedAt': FieldValue.serverTimestamp(),
};

Order _orderFromData(String id, Map<String, dynamic> data) {
  final rawLines = Map<String, dynamic>.from(data['lines'] as Map? ?? {});
  final lines = rawLines.entries.map((entry) {
    final line = Map<String, dynamic>.from(entry.value as Map);
    final itemData = Map<String, dynamic>.from(line['item'] as Map);
    final item = _menuItemFromData(entry.key, itemData);
    return CartLine(item, line['qty'] as int? ?? 1);
  }).toList();
  return Order(
    id: id,
    orderNumber: data['orderNumber'] as String? ?? id,
    storeId: data['storeId'] as String? ?? '',
    storeName: data['storeName'] as String? ?? '',
    customerId: data['customerId'] as String? ?? '',
    customerName: data['customerName'] as String? ?? '',
    customerPhone: data['customerPhone'] as String? ?? '',
    lines: lines,
    pickupTime: data['pickupTime'] as String? ?? '',
    paymentMethod: PaymentMethod.values.firstWhere(
      (value) => value.name == data['paymentMethod'],
      orElse: () => PaymentMethod.cash,
    ),
    note: data['note'] as String? ?? '',
    paid: data['paid'] as bool? ?? false,
    status: OrderStatus.values.firstWhere(
      (value) => value.name == data['status'],
      orElse: () => OrderStatus.pending,
    ),
  );
}

Map<String, dynamic> _notificationData(AppNotification notification) => {
  'title': notification.title,
  'body': notification.body,
  'iconCodePoint': notification.icon.codePoint,
  'ago': notification.ago,
  'orderId': notification.orderId,
  'read': notification.read,
  'updatedAt': FieldValue.serverTimestamp(),
};

AppNotification _notificationFromData(String id, Map<String, dynamic> data) =>
    AppNotification(
      id: id,
      title: data['title'] as String? ?? '',
      body: data['body'] as String? ?? '',
      icon: _notificationIcon(
        data['iconCodePoint'] as int? ?? Icons.notifications_outlined.codePoint,
      ),
      ago: data['ago'] as String? ?? 'Just now',
      orderId: data['orderId'] as String?,
      read: data['read'] as bool? ?? false,
    );

IconData _notificationIcon(int codePoint) {
  const knownIcons = [
    Icons.notifications_outlined,
    Icons.send_outlined,
    Icons.cancel_outlined,
    Icons.storefront_outlined,
    Icons.soup_kitchen_outlined,
    Icons.check_circle_outline,
  ];
  return knownIcons.firstWhere(
    (icon) => icon.codePoint == codePoint,
    orElse: () => Icons.notifications_outlined,
  );
}
