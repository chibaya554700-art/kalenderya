import 'package:flutter/foundation.dart';

import '../services/app_repository.dart';

class BaseViewModel extends ChangeNotifier {
  BaseViewModel(this.repo) {
    repo.addListener(notifyListeners);
  }

  final AppRepository repo;

  @override
  void dispose() {
    repo.removeListener(notifyListeners);
    super.dispose();
  }
}