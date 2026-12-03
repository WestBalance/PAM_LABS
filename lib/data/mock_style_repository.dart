import 'clothing_item.dart';
import 'outfit.dart';
import 'user_profile.dart';
import 'clothing_repository.dart';
import 'outfit_repository.dart';
import 'profile_repository.dart';
import 'mock_data.dart';
import 'result.dart';

// Один переключатель управляет сбоем всех mock-хранилищ.
class MockNetwork {
  bool simulateError = false;
  static const error = 'Сервер не отвечает — повторите попытку';
  Future<bool> fails() async {
    await Future<void>.delayed(const Duration(milliseconds: 800));
    return simulateError;
  }
}

class MockClothingRepository implements ClothingRepository {
  MockClothingRepository(this._network);
  final MockNetwork _network;
  final List<ClothingItem> _items = List.of(mockClothes);
  int _nextId = 1000;

  @override
  Future<Result<List<ClothingItem>>> fetchAll() async {
    if (await _network.fails()) return const Err(MockNetwork.error);
    return Ok(List.of(_items));
  }

  @override
  Future<Result<ClothingItem>> fetchById(int id) async {
    if (await _network.fails()) return const Err(MockNetwork.error);
    final item = _items.where((item) => item.id == id).firstOrNull;
    return item == null ? const Err('Вещь не существует') : Ok(item);
  }

  @override
  Future<Result<ClothingItem>> create(ClothingItem draft) async {
    if (await _network.fails()) return const Err(MockNetwork.error);
    final created = draft.copyWith(id: _nextId++);
    _items.add(created);
    return Ok(created);
  }

  @override
  Future<Result<ClothingItem>> update(ClothingItem item) async {
    if (await _network.fails()) return const Err(MockNetwork.error);
    final index = _items.indexWhere((entry) => entry.id == item.id);
    if (index < 0) return const Err('Вещь не существует');
    _items[index] = item;
    return Ok(item);
  }

  @override
  Future<Result<void>> delete(int id) async {
    if (await _network.fails()) return const Err(MockNetwork.error);
    final index = _items.indexWhere((entry) => entry.id == id);
    if (index < 0) return const Err('Вещь не существует');
    _items.removeAt(index);
    return const Ok(null);
  }
}

class MockOutfitRepository implements OutfitRepository {
  MockOutfitRepository(this._network);
  final MockNetwork _network;
  final List<Outfit> _items = List.of(mockOutfits);
  int _nextId = 1000;

  @override
  Future<Result<List<Outfit>>> fetchAll() async {
    if (await _network.fails()) return const Err(MockNetwork.error);
    return Ok(List.of(_items));
  }

  @override
  Future<Result<Outfit>> fetchById(int id) async {
    if (await _network.fails()) return const Err(MockNetwork.error);
    final item = _items.where((item) => item.id == id).firstOrNull;
    return item == null ? const Err('Образ не существует') : Ok(item);
  }

  @override
  Future<Result<Outfit>> create(Outfit draft) async {
    if (await _network.fails()) return const Err(MockNetwork.error);
    final created = draft.copyWith(id: _nextId++);
    _items.add(created);
    return Ok(created);
  }

  @override
  Future<Result<Outfit>> update(Outfit item) async {
    if (await _network.fails()) return const Err(MockNetwork.error);
    final index = _items.indexWhere((entry) => entry.id == item.id);
    if (index < 0) return const Err('Образ не существует');
    _items[index] = item;
    return Ok(item);
  }

  @override
  Future<Result<void>> delete(int id) async {
    if (await _network.fails()) return const Err(MockNetwork.error);
    final index = _items.indexWhere((entry) => entry.id == id);
    if (index < 0) return const Err('Образ не существует');
    _items.removeAt(index);
    return const Ok(null);
  }
}

class MockProfileRepository implements ProfileRepository {
  MockProfileRepository(this._network);
  final MockNetwork _network;
  @override
  Future<Result<UserProfile>> fetchProfile() async {
    if (await _network.fails()) return const Err(MockNetwork.error);
    return const Ok(mockProfile);
  }
}
