import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'api_client.dart';
import 'api_message.dart';
import 'result.dart';

class FileApi {
  FileApi(this._api);
  final ApiClient _api;
  static const maxBytes = 5 * 1024 * 1024;

  Future<Result<String>> upload(String path) async {
    final token = await _api.tokens.read();
    try {
      if (await File(path).length() > maxBytes) {
        return const Err('Размер фото не должен превышать 5 МБ');
      }
      final request = http.MultipartRequest('POST', _api.uri('/files'))
        ..headers['Authorization'] = 'Bearer ${token ?? ''}'
        ..files.add(await http.MultipartFile.fromPath('file', path));
      // Ограничиваем и отправку, и чтение ответа, а не только будущий JSON.
      final response = await request.send().then(http.Response.fromStream)
          .timeout(const Duration(seconds: 20));
      if (response.statusCode == 401) {
        await _api.sessionDied(token);
        return const Err('Сессия истекла. Войдите снова');
      }
      if (token != await _api.tokens.read()) return const Err('Сессия изменилась');
      if (response.statusCode != 201) return Err(apiMessage(response));
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final url = data['url'] as String;
      if (!RegExp(r'^/files/[0-9]+$').hasMatch(url)) {
        return const Err('Ответ сервера не соответствует контракту');
      }
      return Ok(url);
    } on SocketException {
      return const Err('Нет сети — повторите попытку');
    } on http.ClientException {
      return const Err('Не удалось загрузить фото на сервер');
    } on TimeoutException {
      return const Err('Сервер не отвечает');
    } on FileSystemException {
      return const Err('Не удалось прочитать выбранное фото');
    } on FormatException {
      return const Err('Ответ сервера не соответствует контракту');
    } on TypeError {
      return const Err('Ответ сервера не соответствует контракту');
    }
  }
}
