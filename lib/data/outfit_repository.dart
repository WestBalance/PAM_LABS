import 'outfit.dart';
import 'result.dart';

abstract class OutfitRepository {
  Future<Result<List<Outfit>>> fetchAll();
  Future<Result<Outfit>> fetchById(int id);
  Future<Result<Outfit>> create(Outfit draft);
  Future<Result<Outfit>> update(Outfit item);
  Future<Result<void>> delete(int id);
}
