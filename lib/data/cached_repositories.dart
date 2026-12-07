import 'cache_store.dart';
import 'clothing_item.dart';
import 'clothing_repository.dart';
import 'connection_status.dart';
import 'outfit.dart';
import 'outfit_repository.dart';
import 'profile_repository.dart';
import 'result.dart';
import 'user_profile.dart';

Map<String, dynamic> _clothing(ClothingItem item) => {'id': item.id, ...item.toJson()};
Map<String, dynamic> _outfit(Outfit item) => {
  'id': item.id, ...item.toJson(), 'items': item.items.map(_clothing).toList(),
};

// Кэш — оболочка интерфейса, а не новый источник внутри экранов/моделей.
// Ожидаемые HTTP/401/ошибки контракта никогда не скрываем старой копией.
class CachedClothingRepository implements ClothingRepository {
  CachedClothingRepository(this.remote, this.cache, this.status);
  final ClothingRepository remote;
  final CacheStore cache;
  final ConnectionStatus status;
  int _total = 0;
  @override
  int get totalCount => _total;

  @override
  Future<Result<List<ClothingItem>>> fetchAll({int page = 1, int limit = 20, String? search}) async {
    final owner = await cache.scope();
    final result = await remote.fetchAll(page: page, limit: limit, search: search);
    if (owner != await cache.scope()) return const Err('Сессия изменилась');
    switch (result) {
      case Ok(:final value):
        status.online();
        _total = remote.totalCount;
        await cache.savePage(owner, 'clothes', value.map(_clothing).toList(),
          page: page, limit: limit, total: _total, search: search ?? '');
        return result;
      case Err(:final kind):
        if (kind != FailureKind.network) { status.online(); return result; }
    }
    status.offline();
    final saved = await cache.read(owner, 'clothes');
    if (saved == null) return result;
    try {
      List rows;
      if (saved['complete'] == true) {
        rows = List.of(saved['records'] as List);
        final query = (search ?? '').toLowerCase();
        rows = rows.where((row) => '${row['name']} ${row['category']} ${row['color']}'
          .toLowerCase().contains(query)).toList()
          ..sort((a, b) => (b['id'] as int).compareTo(a['id'] as int));
        _total = rows.length;
        rows = rows.skip((page - 1) * limit).take(limit).toList();
      } else {
        final savedPage = (saved['pages'] as Map)['$page:$limit:${search ?? ''}'] as Map?;
        if (savedPage == null) {
          if (page != 1 || limit != 20 || (search ?? '').isNotEmpty) {
            return const Err('Эта страница не сохранена. Подключите сервер');
          }
          rows = List.of(saved['records'] as List)
            ..sort((a, b) => (b['id'] as int).compareTo(a['id'] as int));
          rows = rows.take(limit).toList();
          _total = saved['total'] as int;
          if (rows.isEmpty && _total > 0) return result;
        } else {
          rows = savedPage['items'] as List;
          _total = savedPage['total'] as int;
        }
      }
      final items = rows.map((row) => ClothingItem.fromJson(row as Map<String, dynamic>)).toList();
      status.offline(cached: true);
      return Ok(items);
    } on TypeError { return const Err('Кэш повреждён. Подключите сервер и обновите список'); }
  }

  @override
  Future<Result<ClothingItem>> fetchById(int id) async {
    final owner = await cache.scope();
    final result = await remote.fetchById(id);
    if (owner != await cache.scope()) return const Err('Сессия изменилась');
    if (result case Ok(:final value)) {
      status.online();
      await cache.put(owner, 'clothes', _clothing(value));
      return result;
    }
    final error = result as Err<ClothingItem>;
    if (error.kind != FailureKind.network) { status.online(); return result; }
    status.offline();
    final saved = await cache.read(owner, 'clothes');
    if ((saved?['removed'] as List? ?? []).contains(id)) {
      return const Err('Запись не существует', kind: FailureKind.http);
    }
    try {
      final row = (saved?['records'] as List? ?? []).where((row) => row['id'] == id).firstOrNull;
      if (row == null) return result;
      final item = ClothingItem.fromJson(row as Map<String, dynamic>);
      status.offline(cached: true);
      return Ok(item);
    } on TypeError { return result; }
  }

  Future<Result<ClothingItem>> _write(ClothingItem item, bool create) async {
    final owner = await cache.scope();
    final result = create ? await remote.create(item) : await remote.update(item);
    if (owner != await cache.scope()) return const Err('Сессия изменилась');
    switch (result) {
      case Ok(:final value):
        status.online();
        await cache.put(owner, 'clothes', _clothing(value), created: create);
      case Err(:final kind):
        if (kind == FailureKind.network) status.offline(); else status.online();
    }
    return result; // Офлайн-очереди нет: успешную запись не имитируем.
  }
  @override
  Future<Result<ClothingItem>> create(ClothingItem item) => _write(item, true);
  @override
  Future<Result<ClothingItem>> update(ClothingItem item) => _write(item, false);
  @override
  Future<Result<void>> delete(int id) async {
    final owner = await cache.scope();
    final result = await remote.delete(id);
    if (owner != await cache.scope()) return const Err('Сессия изменилась');
    switch (result) {
      case Ok(): status.online(); await cache.remove(owner, 'clothes', id);
      case Err(:final kind):
        if (kind == FailureKind.network) status.offline(); else status.online();
    }
    return result;
  }
}

class CachedOutfitRepository implements OutfitRepository {
  CachedOutfitRepository(this.remote, this.cache, this.status);
  final OutfitRepository remote;
  final CacheStore cache;
  final ConnectionStatus status;

  @override
  Future<Result<List<Outfit>>> fetchAll() async {
    final owner = await cache.scope();
    final result = await remote.fetchAll();
    if (owner != await cache.scope()) return const Err('Сессия изменилась');
    switch (result) {
      case Ok(:final value):
        status.online();
        await cache.savePage(owner, 'outfits', value.map(_outfit).toList(),
          page: 1, limit: value.length, total: value.length, full: true);
        return result;
      case Err(:final kind):
        if (kind != FailureKind.network) { status.online(); return result; }
    }
    status.offline();
    final saved = await cache.read(owner, 'outfits');
    if (saved == null || saved['complete'] != true) return result;
    try {
      final items = (saved['records'] as List).map((row) => Outfit.fromJson(row as Map<String, dynamic>)).toList();
      status.offline(cached: true);
      return Ok(items);
    } on TypeError { return result; }
  }

  @override
  Future<Result<Outfit>> fetchById(int id) async {
    final result = await fetchAll();
    switch (result) {
      case Ok(:final value):
        final outfit = value.where((item) => item.id == id).firstOrNull;
        return outfit == null ? const Err('Запись не существует') : Ok(outfit);
      case Err(:final msg, :final kind): return Err(msg, kind: kind);
    }
  }

  Future<Result<Outfit>> _write(Outfit item, bool create) async {
    final owner = await cache.scope();
    final result = create ? await remote.create(item) : await remote.update(item);
    if (owner != await cache.scope()) return const Err('Сессия изменилась');
    switch (result) {
      case Ok(:final value):
        status.online(); await cache.put(owner, 'outfits', _outfit(value), created: create);
      case Err(:final kind):
        if (kind == FailureKind.network) status.offline(); else status.online();
    }
    return result;
  }
  @override
  Future<Result<Outfit>> create(Outfit item) => _write(item, true);
  @override
  Future<Result<Outfit>> update(Outfit item) => _write(item, false);
  @override
  Future<Result<void>> delete(int id) async {
    final owner = await cache.scope();
    final result = await remote.delete(id);
    if (owner != await cache.scope()) return const Err('Сессия изменилась');
    switch (result) {
      case Ok(): status.online(); await cache.remove(owner, 'outfits', id);
      case Err(:final kind):
        if (kind == FailureKind.network) status.offline(); else status.online();
    }
    return result;
  }
}

class CachedProfileRepository implements ProfileRepository {
  CachedProfileRepository(this.remote, this.cache, this.status);
  final ProfileRepository remote;
  final CacheStore cache;
  final ConnectionStatus status;
  @override
  Future<Result<UserProfile>> fetchProfile() async {
    final owner = await cache.scope();
    final result = await remote.fetchProfile();
    if (owner != await cache.scope()) return const Err('Сессия изменилась');
    switch (result) {
      case Ok(:final value):
        status.online();
        await cache.write(owner, 'profile', {'name': value.name, 'email': value.email,
          'city': value.city, 'style': value.style});
        return result;
      case Err(:final kind):
        if (kind != FailureKind.network) { status.online(); return result; }
    }
    status.offline();
    final saved = await cache.read(owner, 'profile');
    if (saved == null) return result;
    try {
      final profile = UserProfile.fromJson(saved);
      status.offline(cached: true);
      return Ok(profile);
    } on TypeError { return result; }
  }
}
