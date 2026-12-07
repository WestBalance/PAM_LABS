import 'api_client.dart';
import 'profile_repository.dart';
import 'user_profile.dart';
import 'result.dart';

class HttpProfileRepository implements ProfileRepository {
  HttpProfileRepository(this._api);
  final ApiClient _api;
  @override
  Future<Result<UserProfile>> fetchProfile() => _api.request(
    'GET', '/profile', decode: (data) => UserProfile.fromJson(data as Map<String, dynamic>),
  );
}
