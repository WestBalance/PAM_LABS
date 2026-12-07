import 'package:flutter/foundation.dart';
import '../data/outfit.dart';
import '../data/outfit_repository.dart';
import '../data/result.dart';
import '../services/outfit_generator.dart';
import '../data/clothing_item.dart';

class OutfitsModel extends ChangeNotifier {
  OutfitsModel(this._repository);
  final OutfitRepository _repository;
  List<Outfit> _items = [];
  bool _loading = false;
  String? _error;

  List<Outfit> get items => List.unmodifiable(_items);
  int get count => _items.length;
  bool get isLoading => _loading;
  String? get error => _error;
  Outfit? byId(int id) => _items.where((item) => item.id == id).firstOrNull;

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
    switch (await _repository.fetchAll()) {
      case Ok(:final value): _items = value;
      case Err(:final msg): _error = msg;
    }
    _loading = false;
    notifyListeners();
  }

  Future<String?> add(Outfit draft) async {
    switch (await _repository.create(draft)) {
      case Ok(:final value):
        _items = [..._items, value];
        notifyListeners();
        return null;
      case Err(:final msg): return msg;
    }
  }

  Future<String?> update(Outfit item) async {
    switch (await _repository.update(item)) {
      case Ok(:final value):
        _items = [for (final old in _items) if (old.id == value.id) value else old];
        if (_current?.id == value.id) _current = value;
        notifyListeners();
        return null;
      case Err(:final msg): return msg;
    }
  }

  Future<String?> remove(int id) async {
    switch (await _repository.delete(id)) {
      case Ok():
        _items = _items.where((item) => item.id != id).toList();
        if (_current?.id == id) _current = null;
        notifyListeners();
        return null;
      case Err(:final msg): return msg;
    }
  }

  Outfit? _current;
  Outfit? get current => _current;

  String? generate(List<ClothingItem> clothes, {
    required String season, required String occasion, double? temperature,
  }) {
    switch (generateOutfit(clothes, season: season, occasion: occasion,
        temperature: temperature)) {
      case Ok(:final value):
        _current = value;
        notifyListeners();
        return null;
      case Err(:final msg): return msg;
    }
  }

  Future<String?> saveCurrent(List<ClothingItem> wardrobe) async {
    final draft = _current;
    if (draft == null) return 'Сначала сформируйте образ';
    if (draft.id != 0) return 'Этот образ уже сохранён';
    if (draft.resolveItems(wardrobe).length != draft.items.length) {
      return 'Вещь из образа удалена. Выполните подбор заново';
    }
    // Сохраняем свежие поля вещей, а id выдаёт repository.
    final actual = Outfit(0, draft.name, draft.occasion, draft.season,
        draft.weather, draft.resolveItems(wardrobe));
    switch (await _repository.create(actual)) {
      case Ok(:final value):
        _items = [..._items, value];
        // За время запроса пользователь мог сформировать другой образ.
        if (identical(_current, draft)) _current = value;
        notifyListeners();
        return null;
      case Err(:final msg): return msg;
    }
  }
}
