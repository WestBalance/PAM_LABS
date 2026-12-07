import 'package:flutter/foundation.dart';
import '../data/clothing_item.dart';
import '../data/clothing_repository.dart';
import '../data/result.dart';

class WardrobeModel extends ChangeNotifier {
  WardrobeModel(this._repository);
  final ClothingRepository _repository;
  List<ClothingItem> _items = [];
  List<ClothingItem> _visible = [];
  final Set<int> _missing = {};
  bool _loading = false;
  bool _loadingMore = false;
  bool _hasMore = false;
  bool _disposed = false;
  String? _error;
  String? _moreError;
  String _search = '';
  int _page = 1;
  int _total = 0;
  int _revision = 0;
  static const _limit = 20;

  List<ClothingItem> get items => List.unmodifiable(_items);
  List<ClothingItem> get visibleItems => List.unmodifiable(_visible);
  int get count => _total;
  bool get isLoading => _loading;
  bool get hasMore => _hasMore;
  bool get isLoadingMore => _loadingMore;
  String? get error => _error;
  String? get moreError => _moreError;
  ClothingItem? byId(int id) => _items.where((item) => item.id == id).firstOrNull;
  bool isMissing(int id) => _missing.contains(id);
  bool needsItem(int id) => byId(id) == null && !_missing.contains(id);

  @override
  void dispose() {
    _disposed = true;
    _revision++;
    super.dispose();
  }

  void _merge(List<ClothingItem> values) {
    final known = {for (final item in _items) item.id: item};
    for (final item in values) { known[item.id] = item; _missing.remove(item.id); }
    _items = known.values.toList();
  }

  Future<void> load({String? search}) async {
    _search = search ?? _search;
    final revision = ++_revision;
    _loading = true;
    _loadingMore = false;
    _error = null;
    _moreError = null;
    _page = 1;
    notifyListeners();
    final result = await _repository.fetchAll(limit: _limit, search: _search);
    if (_disposed || revision != _revision) return;
    switch (result) {
      case Ok(:final value):
        _visible = value;
        _merge(value);
        _hasMore = value.length == _limit;
        if (_search.isEmpty) _total = _repository.totalCount;
      case Err(:final msg): _error = msg;
    }
    _loading = false;
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (_loadingMore || _loading || !_hasMore || _moreError != null) return;
    // itemBuilder может вызвать этот метод: до await не извещаем во время build.
    _loadingMore = true;
    final revision = _revision;
    final result = await _repository.fetchAll(page: _page + 1, limit: _limit, search: _search);
    if (_disposed || revision != _revision) return;
    switch (result) {
      case Ok(:final value):
        _page++;
        final ids = _visible.map((item) => item.id).toSet();
        _visible = [..._visible, ...value.where((item) => !ids.contains(item.id))];
        _merge(value);
        _hasMore = value.length == _limit;
      case Err(:final msg): _moreError = msg;
    }
    _loadingMore = false;
    notifyListeners();
  }

  void retryMore() {
    _moreError = null;
    loadMore();
    notifyListeners();
  }

  Future<void> ensureItems(Iterable<int> ids) async {
    if (_loading) return;
    final wanted = ids.where(needsItem).toList();
    if (wanted.isEmpty) return;
    final revision = ++_revision;
    _loading = true;
    _loadingMore = false;
    _error = null;
    notifyListeners();
    for (final id in wanted) {
      final result = await _repository.fetchById(id);
      if (_disposed || revision != _revision) return;
      switch (result) {
        case Ok(:final value): _merge([value]);
        case Err(:final msg):
          if (msg == 'Запись не существует') { _missing.add(id); }
          else { _error = msg; }
      }
      if (_error != null) break;
    }
    _loading = false;
    notifyListeners();
  }

  // Генератор должен видеть весь гардероб, а не только открытую страницу.
  Future<Result<List<ClothingItem>>> readAll() async {
    final all = <ClothingItem>[];
    for (var page = 1; ; page++) {
      final result = await _repository.fetchAll(page: page, limit: 100);
      if (_disposed) return const Err('Сессия закрыта');
      switch (result) {
        case Err(:final msg): return Err(msg);
        case Ok(:final value):
          all.addAll(value);
          if (value.length < 100) {
            _items = all;
            _total = all.length;
            notifyListeners();
            return Ok(List.unmodifiable(all));
          }
      }
    }
  }

  void _invalidatePages() {
    // После вставки/удаления offset сдвинулся: начнём повтор с первой страницы,
    // склеивая ответы по id. Так не пропустим запись на границе страниц.
    _revision++;
    _page = 0;
    _loading = false;
    _error = null;
    _loadingMore = false;
    _hasMore = true;
    _moreError = null;
  }

  Future<String?> add(ClothingItem draft) async {
    final result = await _repository.create(draft);
    if (_disposed) return 'Сессия закрыта';
    switch (result) {
      case Ok(:final value):
        _merge([value]);
        if ('${value.name} ${value.category} ${value.color}'.toLowerCase().contains(_search.toLowerCase())) {
          _visible = [value, ..._visible];
        }
        _total++;
        _invalidatePages();
        notifyListeners();
        return null;
      case Err(:final msg): return msg;
    }
  }

  Future<String?> update(ClothingItem item) async {
    final result = await _repository.update(item);
    if (_disposed) return 'Сессия закрыта';
    switch (result) {
      case Ok(:final value):
        _merge([value]);
        _visible = [for (final old in _visible) if (old.id == value.id) value else old];
        _invalidatePages();
        notifyListeners();
        return null;
      case Err(:final msg): return msg;
    }
  }

  Future<String?> remove(int id) async {
    final result = await _repository.delete(id);
    if (_disposed) return 'Сессия закрыта';
    switch (result) {
      case Ok():
        _items = _items.where((item) => item.id != id).toList();
        _visible = _visible.where((item) => item.id != id).toList();
        _missing.add(id);
        if (_total > 0) _total--;
        _invalidatePages();
        notifyListeners();
        return null;
      case Err(:final msg): return msg;
    }
  }
}
