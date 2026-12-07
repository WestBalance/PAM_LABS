import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'api_message.dart';
import 'result.dart';
import 'token_store.dart';

// Три слоя отказа обрабатываются один раз, одинаково для всех Repository.
class ApiClient {
  ApiClient(this.baseUrl, this.tokens, {this.onUnauthorized, http.Client? client})
      : _client = client ?? http.Client();
  final String baseUrl;
  final TokenStore tokens;
  final void Function()? onUnauthorized;
  final http.Client _client;
  bool _invalidating = false;
  static const timeout = Duration(seconds: 8);

  Uri uri(String path, [Map<String, String>? query]) =>
      Uri.parse('${baseUrl.replaceAll(RegExp(r'/+$'), '')}$path')
          .replace(queryParameters: query);

  Future<Result<T>> request<T>(String method, String path, {
    required T Function(dynamic) decode,
    Object? body, Map<String, String>? query,
    bool authenticated = true, int expectedStatus = 200,
  }) async {
    final token = authenticated ? await tokens.read() : null;
    try {
      final request = http.Request(method, uri(path, query));
      request.headers['Content-Type'] = 'application/json';
      if (authenticated) request.headers['Authorization'] = 'Bearer ${token ?? ''}';
      if (body != null) request.body = jsonEncode(body);
      final response = await _client.send(request)
          .then(http.Response.fromStream).timeout(timeout);
      if (authenticated && response.statusCode == 401) {
        await sessionDied(token);
        return const Err('Сессия истекла. Войдите снова', kind: FailureKind.session);
      }
      // Запоздалый ответ прошлого аккаунта не попадает в новый сеанс.
      if (authenticated && token != await tokens.read()) {
        return const Err('Сессия изменилась. Повторите запрос');
      }
      // Слой 2: HTTP-ошибка — значение, а не исключение http.get.
      if (response.statusCode != expectedStatus) {
        return Err(apiMessage(response, login: path == '/auth/login'), kind: FailureKind.http);
      }
      // 204 не имеет JSON-тела: удаление не должно пытаться его разбирать.
      final data = response.statusCode == 204 ? null : jsonDecode(response.body);
      return Ok(decode(data));
    } on SocketException {
      return const Err('Нет сети — проверьте подключение и адрес сервера', kind: FailureKind.network);
    } on http.ClientException {
      return const Err('Не удалось подключиться к серверу', kind: FailureKind.network);
    } on TimeoutException {
      return const Err('Сервер не отвечает — повторите попытку', kind: FailureKind.network);
    } on FormatException {
      return const Err('Ответ сервера не соответствует контракту');
    } on TypeError {
      return const Err('Ответ сервера не соответствует контракту');
    }
  }

  Future<void> sessionDied(String? requestToken) async {
    // Не стираем новый token из-за запоздалого 401 предыдущего запроса.
    if (_invalidating) return;
    _invalidating = true;
    try {
      if (requestToken != await tokens.read()) return;
      await tokens.clear();
      onUnauthorized?.call();
    } finally {
      _invalidating = false;
    }
  }

  void close() => _client.close();
}
