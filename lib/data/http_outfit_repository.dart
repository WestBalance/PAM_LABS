import 'api_client.dart';
import 'outfit.dart';
import 'outfit_repository.dart';
import 'result.dart';

class HttpOutfitRepository implements OutfitRepository {
  HttpOutfitRepository(this._api);
  final ApiClient _api;

  @override
  Future<Result<List<Outfit>>> fetchAll() async {
    final all = <Outfit>[];
    // Сохранённых образов немного; интерфейс L4 возвращает полный список.
    // Читаем все серверные страницы, а не молча обрезаем на первых двадцати.
    for (var page = 1; ; page++) {
      final result = await _api.request<List<Outfit>>('GET', '/outfits',
        query: {'page': '$page', 'limit': '100'},
        decode: (data) => ((data as Map<String, dynamic>)['items'] as List)
          .map((item) => Outfit.fromJson(item as Map<String, dynamic>)).toList(),
      );
      switch (result) {
        case Err(:final msg, :final kind): return Err(msg, kind: kind);
        case Ok(:final value):
          all.addAll(value);
          if (value.length < 100) return Ok(all);
      }
    }
  }

  @override
  Future<Result<Outfit>> fetchById(int id) => _api.request(
    'GET', '/outfits/$id', decode: (data) => Outfit.fromJson(data as Map<String, dynamic>),
  );

  @override
  Future<Result<Outfit>> create(Outfit draft) => _api.request(
    'POST', '/outfits', body: draft.toJson(), expectedStatus: 201,
    decode: (data) => Outfit.fromJson(data as Map<String, dynamic>),
  );

  @override
  Future<Result<Outfit>> update(Outfit item) => _api.request(
    'PUT', '/outfits/${item.id}', body: item.toJson(),
    decode: (data) => Outfit.fromJson(data as Map<String, dynamic>),
  );

  @override
  Future<Result<void>> delete(int id) => _api.request<void>(
    'DELETE', '/outfits/$id', expectedStatus: 204, decode: (_) {},
  );
}
