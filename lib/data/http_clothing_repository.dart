import 'api_client.dart';
import 'clothing_item.dart';
import 'clothing_repository.dart';
import 'result.dart';

class HttpClothingRepository implements ClothingRepository {
  HttpClothingRepository(this._api);
  final ApiClient _api;

  int _total = 0;
  @override
  int get totalCount => _total;

  @override
  Future<Result<List<ClothingItem>>> fetchAll({int page = 1, int limit = 20, String? search}) =>
    _api.request('GET', '/clothes', query: {
      'page': '$page', 'limit': '$limit',
      if (search != null && search.isNotEmpty) 'search': search,
    }, decode: (data) {
      final envelope = data as Map<String, dynamic>;
      _total = envelope['total'] as int;
      return (envelope['items'] as List)
        .map((item) => ClothingItem.fromJson(item as Map<String, dynamic>)).toList();
    });

  @override
  Future<Result<ClothingItem>> fetchById(int id) => _api.request(
    'GET', '/clothes/$id', decode: (data) => ClothingItem.fromJson(data as Map<String, dynamic>),
  );

  @override
  Future<Result<ClothingItem>> create(ClothingItem draft) => _api.request(
    'POST', '/clothes', body: draft.toJson(), expectedStatus: 201,
    decode: (data) => ClothingItem.fromJson(data as Map<String, dynamic>),
  );

  @override
  Future<Result<ClothingItem>> update(ClothingItem item) => _api.request(
    'PUT', '/clothes/${item.id}', body: item.toJson(),
    decode: (data) => ClothingItem.fromJson(data as Map<String, dynamic>),
  );

  @override
  Future<Result<void>> delete(int id) => _api.request<void>(
    'DELETE', '/clothes/$id', expectedStatus: 204, decode: (_) {},
  );
}
