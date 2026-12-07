import 'clothing_item.dart';
import 'result.dart';

abstract class ClothingRepository {
  // Метаданные последнего списка нужны счётчику, даже если загружена одна страница.
  int get totalCount;
  Future<Result<List<ClothingItem>>> fetchAll({int page = 1, int limit = 20, String? search});
  Future<Result<ClothingItem>> fetchById(int id);
  Future<Result<ClothingItem>> create(ClothingItem draft);
  Future<Result<ClothingItem>> update(ClothingItem item);
  Future<Result<void>> delete(int id);
}
