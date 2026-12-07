import 'dart:convert';
import 'package:http/http.dart' as http;

String apiMessage(http.Response response, {bool login = false}) {
  try {
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final error = data['error'] as Map<String, dynamic>;
    final code = error['code'] as String;
    return switch (code) {
      'VALIDATION_ERROR' => 'Отправленные данные недействительны',
      'UNAUTHORIZED' => login ? 'Неверный e-mail или пароль' : 'Сессия истекла. Войдите снова',
      'EMAIL_TAKEN' => 'Аккаунт с этим e-mail уже существует',
      'NOT_FOUND' => 'Запись не существует',
      'FILE_TOO_LARGE' => 'Размер файла не должен превышать 5 МБ',
      _ => 'Ошибка сервера ($code)',
    };
  } on FormatException {
    return 'Ошибка сервера (${response.statusCode})';
  } on TypeError {
    return 'Ошибка сервера (${response.statusCode})';
  }
}
