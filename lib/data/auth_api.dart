import 'api_client.dart';
import 'result.dart';

class AuthApi {
  AuthApi(this._api, {this.onSessionChanged});
  final ApiClient _api;
  final void Function()? onSessionChanged;

  Future<Result<void>> register(String email, String password, String name) =>
      _post('/auth/register', {'email': email, 'password': password, 'name': name}, 201);
  Future<Result<void>> login(String email, String password) =>
      _post('/auth/login', {'email': email, 'password': password}, 200);

  Future<Result<void>> _post(String path, Map<String, String> body, int status) async {
    final result = await _api.request<String>('POST', path, body: body,
      authenticated: false, expectedStatus: status,
      decode: (data) {
        final token = (data as Map<String, dynamic>)['token'] as String;
        if (token.isEmpty) throw const FormatException('Empty token');
        return token;
      },
    );
    switch (result) {
      case Ok(:final value):
        await _api.tokens.save(value); // Пароль никогда не сохраняется в prefs.
        onSessionChanged?.call();
        return const Ok(null);
      case Err(:final msg): return Err(msg);
    }
  }

  Future<void> logout() async {
    await _api.tokens.clear();
    onSessionChanged?.call();
  }
}
