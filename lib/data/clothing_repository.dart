import 'clothing_item.dart';
import 'result.dart';

abstract class ClothingRepository {
  Future<Result<List<ClothingItem>>> fetchAll();
  Future<Result<ClothingItem>> fetchById(int id);
  Future<Result<ClothingItem>> create(ClothingItem draft);
  Future<Result<ClothingItem>> update(ClothingItem item);
  Future<Result<void>> delete(int id);
}
