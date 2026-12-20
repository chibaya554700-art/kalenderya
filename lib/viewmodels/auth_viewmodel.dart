import '../core/base_viewmodel.dart';
import '../models/models.dart';

class AuthViewModel extends BaseViewModel {
  AuthViewModel(super.repo);

  bool busy = false;
  String? error;

  AppUser? get user => repo.user;
  AccountRole get role => user?.role ?? AccountRole.customer;
  bool get hasStore => user?.hasStore ?? false;

  String get firstName {
    final n = (user?.name ?? '').trim();
    return n.isEmpty ? '' : n.split(' ').first;
  }

  String get initials {
    final parts = (user?.name ?? '')
        .trim()
        .split(' ')
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Future<bool> login(String email, String password) async {
    busy = true;
    error = null;
    notifyListeners();
    error = await repo.signIn(email.trim(), password);
    busy = false;
    notifyListeners();
    return error == null;
  }

  Future<bool> signUp(
    String name,
    String phone,
    String email,
    String password,
    AccountRole role,
  ) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      error = await repo.signUp(
        name.trim(),
        phone.trim(),
        email.trim(),
        password,
        role,
      );
    } catch (e) {
      error = 'Could not create your account. Please try again.';
    }
    busy = false;
    notifyListeners();
    return error == null;
  }

  Future<void> sendReset(String email) =>
      Future.delayed(const Duration(milliseconds: 400));

  void clearError() {
    error = null;
    notifyListeners();
  }

  void logout() {
    repo.signOut();
    notifyListeners();
  }

  void updateProfile(String name, String phone) =>
      repo.updateProfile(name: name.trim(), phone: phone.trim());

  Future<void> openStore({
    required String name,
    required String category,
    required String location,
    required String description,
    required bool cash,
    required bool online,
    String? photoUrl,
  }) async {
    await repo.createStore(
      name: name.trim(),
      category: category,
      location: location.trim(),
      description: description.trim(),
      acceptsCash: cash,
      acceptsOnline: online,
      photoUrl: photoUrl,
    );
    notifyListeners();
  }
}
