import '../core/base_viewmodel.dart';
import '../models/models.dart';

/// Browse karenderyas, search, pick a date, read menus.
class CustomerViewModel extends BaseViewModel {
  CustomerViewModel(super.repo) {
    // Fake loading time so the skeleton screen (28) is visible.
    Future.delayed(const Duration(milliseconds: 900), () {
      loading = false;
      notifyListeners();
    });
  }

  static const categories = ['All', 'Ulam', 'Silog', 'Merienda', 'Drinks'];

  bool loading = true;
  String query = '';
  String category = 'All';
  int dayIndex = 0;

  List<DateTime> get days {
    final n = DateTime.now();
    return List.generate(5, (i) => DateTime(n.year, n.month, n.day + i));
  }

  List<Store> get openStores => repo.stores.where((s) => s.isOpen).toList();

  int get openCount => openStores.length;

  List<Store> get stores {
    final q = query.trim().toLowerCase();
    return repo.stores.where((s) {
      if (category != 'All' && s.category != category) return false;
      if (q.isEmpty) return true;
      final dish = repo
          .itemsOf(s.id, dayOffset: dayIndex)
          .any((i) => i.name.toLowerCase().contains(q));
      return s.name.toLowerCase().contains(q) ||
          s.category.toLowerCase().contains(q) ||
          dish;
    }).toList();
  }

  Store? store(String id) => repo.storeById(id);

  RatingSummary? storeRating(String storeId) => repo.storeRating(storeId);

  RatingSummary? menuItemRating(String itemId) =>
      repo.menuItemRating(itemId);

  int portionsLeft(Store s) => repo
      .itemsOf(s.id, dayOffset: dayIndex)
      .fold(0, (total, item) => total + item.left);

  List<MenuItem> menuOf(Store s) => repo.itemsOf(s.id, dayOffset: dayIndex);

  MenuItem? item(String storeId, String itemId) {
    for (final i in repo.menuForStore(storeId)) {
      if (i.id == itemId) return i;
    }
    return null;
  }

  void setQuery(String v) {
    query = v;
    notifyListeners();
  }

  void setCategory(String c) {
    category = c;
    notifyListeners();
  }

  void setDay(int i) {
    dayIndex = i;
    notifyListeners();
  }

  void nextDay() => setDay((dayIndex + 1) % days.length);

  void reportStore({
    required String storeId,
    required String reason,
    required String details,
  }) =>
      repo.reportStore(storeId: storeId, reason: reason, details: details);
}
