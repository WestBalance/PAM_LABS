import 'package:flutter/foundation.dart';
import '../data/profile_repository.dart';
import '../data/result.dart';
import '../data/user_profile.dart';

class ProfileModel extends ChangeNotifier {
  ProfileModel(this._repository);
  final ProfileRepository _repository;
  UserProfile? _profile;
  bool _loading = false;
  String? _error;
  UserProfile? get profile => _profile;
  bool get isLoading => _loading;
  String? get error => _error;

  bool _disposed = false;
  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }
  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> load() async {
    if (_loading) return;
    _loading = true;
    _error = null;
    notifyListeners();
    switch (await _repository.fetchProfile()) {
      case Ok(:final value): _profile = value;
      case Err(:final msg): _error = msg;
    }
    _loading = false;
    notifyListeners();
  }
}
