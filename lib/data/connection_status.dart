import 'package:flutter/foundation.dart';

class ConnectionStatus extends ChangeNotifier {
  bool _offline = false;
  bool _usingCache = false;
  int _revision = 0;
  bool get isOffline => _offline;
  bool get usingCache => _usingCache;
  int get revision => _revision;

  void online() => _set(false, false);
  void offline({bool cached = false}) => _set(true, cached || _usingCache);
  void _set(bool offline, bool cached) {
    if (_offline == offline && _usingCache == cached) return;
    _offline = offline;
    _usingCache = cached;
    _revision++;
    notifyListeners();
  }
}
