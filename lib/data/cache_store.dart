import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'api_client.dart';
import 'token_store.dart';

// Маленький файловый кэш. Разделяем по серверу и пользователю, не по самому JWT:
// новый token того же аккаунта должен видеть свой прежний кэш.
class CacheStore {
  CacheStore(this.tokens, this.baseUrl, {Future<Directory> Function()? directory})
      : _directory = directory ?? getApplicationSupportDirectory;
  final TokenStore tokens;
  final String baseUrl;
  final Future<Directory> Function() _directory;
  Future<void> _queue = Future.value();
  Future<void> _serialized(Future<void> Function() action) {
    final next = _queue.then((_) => action());
    _queue = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  Future<String?> scope() async {
    final token = await tokens.read();
    if (token == null) return null;
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;
      final payload = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))))
          as Map<String, dynamic>;
      final sub = payload['sub'] as String;
      final expiry = payload['exp'] as num;
      if (sub.isEmpty || expiry <= DateTime.now().millisecondsSinceEpoch / 1000) return null;
      // Это только ключ каталога. Проверку подписи/прав по-прежнему делает сервер.
      return base64Url.encode(utf8.encode('${baseUrl.replaceAll(RegExp(r'/+$'), '')}|$sub'));
    } on FormatException { return null; }
      on TypeError { return null; }
  }

  Future<Directory> _folder(String scope) async {
    final root = await _directory();
    return Directory('${root.path}/stylematch_cache_v1/$scope').create(recursive: true);
  }

  Future<Map<String, dynamic>?> read(String? scope, String kind) async {
    if (scope == null) return null;
    try {
      final folder = await _folder(scope);
      final file = File('${folder.path}/$kind.json');
      if (!await file.exists()) return null;
      final data = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      if (kind != 'profile') {
        if (data['records'] is! List || data['pages'] is! Map || data['total'] is! int ||
            data['complete'] is! bool || data['removed'] is! List) return null;
        if ((data['records'] as List).any((row) => row is! Map<String, dynamic> || row['id'] is! int)) return null;
        if (kind == 'outfits' && (data['records'] as List).any((row) => row['items'] is! List)) return null;
      }
      return data;
    } on FileSystemException { return null; }
      on PlatformException { return null; }
      on FormatException { return null; }
      on TypeError { return null; }
  }

  Future<void> write(String? scope, String kind, Map<String, dynamic> data) async {
    if (scope == null) return;
    try {
      final folder = await _folder(scope);
      final file = File('${folder.path}/$kind.json');
      final temporary = File('${file.path}.${DateTime.now().microsecondsSinceEpoch}.tmp');
      await temporary.writeAsString(jsonEncode(data), flush: true);
      await temporary.rename(file.path);
    } on FileSystemException {
      // Ошибка кэша не превращает успешную запись на сервере в неудачную.
    } on PlatformException { /* На платформе может быть недоступен каталог. */ }
  }

  Future<void> savePage(String? scope, String kind, List<Map<String, dynamic>> rows,
      {required int page, required int limit, required int total, String search = '',
       bool full = false}) => _serialized(() async {
    final old = await read(scope, kind) ?? {};
    final reset = full || (page == 1 && search.isEmpty);
    final records = <int, Map<String, dynamic>>{};
    if (!reset) {
      for (final row in (old['records'] as List? ?? [])) {
        final record = row as Map<String, dynamic>;
        records[record['id'] as int] = record;
      }
    }
    for (final row in rows) {
      if (!(old['removed'] as List? ?? []).contains(row['id'])) records[row['id'] as int] = row;
    }
    final pages = reset ? <String, dynamic>{} : Map<String, dynamic>.from(old['pages'] as Map? ?? {});
    pages['$page:$limit:$search'] = {'items': rows, 'total': total};
    await write(scope, kind, {
      'records': records.values.toList(), 'pages': pages,
      'total': search.isEmpty ? total : old['total'] ?? 0,
      'complete': full || (search.isEmpty && records.length >= total) || (!reset && old['complete'] == true),
      'removed': old['removed'] ?? [], 'updatedAt': DateTime.now().toIso8601String(),
    });
  });

  Future<void> put(String? scope, String kind, Map<String, dynamic> row, {bool created = false}) => _serialized(() async {
    final old = await read(scope, kind) ?? {};
    final records = <int, Map<String, dynamic>>{
      for (final item in (old['records'] as List? ?? []))
        (item as Map<String, dynamic>)['id'] as int: item,
    };
    final id = row['id'] as int;
    records[id] = row;
    await write(scope, kind, {...old, 'records': records.values.toList(), 'pages': {},
      'total': (old['total'] as int? ?? 0) + (created ? 1 : 0),
      'complete': old['complete'] == true,
      'removed': (old['removed'] as List? ?? []).where((value) => value != id).toList(),
    });
    if (kind == 'clothes') await _refreshOutfitItems(scope, id, row);
  });

  Future<void> remove(String? scope, String kind, int id) => _serialized(() async {
    final old = await read(scope, kind) ?? {};
    final total = old['total'] as int? ?? 0;
    await write(scope, kind, {...old,
      'records': (old['records'] as List? ?? []).where((row) => row['id'] != id).toList(),
      'complete': old['complete'] == true,
      'pages': {}, 'removed': {...(old['removed'] as List? ?? []), id}.toList(),
      'total': total > 0 ? total - 1 : 0,
    });
    if (kind == 'clothes') await _refreshOutfitItems(scope, id, null);
  });

  Future<void> _refreshOutfitItems(String? scope, int id, Map<String, dynamic>? replacement) async {
    final saved = await read(scope, 'outfits');
    if (saved == null) return;
    final records = <Map<String, dynamic>>[];
    for (final raw in saved['records'] as List) {
      final outfit = raw as Map<String, dynamic>;
      final items = <dynamic>[];
      for (final item in outfit['items'] as List) {
        if (item['id'] != id) { items.add(item); }
        else if (replacement != null) { items.add(replacement); }
      }
      records.add({...outfit, 'items': items});
    }
    await write(scope, 'outfits', {...saved, 'records': records, 'pages': {}});
  }

  Future<Uint8List?> photo(String url, ApiClient api) async {
    final owner = await scope();
    if (owner == null) return null;
    File? file;
    try {
      final folder = await _folder(owner);
      final name = base64Url.encode(utf8.encode(url));
      file = File('${folder.path}/photo_$name');
      if (await file.exists()) return await file.readAsBytes();
    } on IOException { /* Без доступного кэша всё равно попробуем сеть. */ }
      on PlatformException { /* Каталог может быть недоступен. */ }
    try {
      final response = await http.get(api.uri(url)).timeout(ApiClient.timeout);
      if (response.statusCode != 200 || owner != await scope()) return null;
      if (file != null) {
        try { await file.writeAsBytes(response.bodyBytes, flush: true); }
        on IOException { /* Фото покажем и без записи на диск. */ }
      }
      return response.bodyBytes;
    } on IOException { return null; }
      on http.ClientException { return null; }
      on TimeoutException { return null; }
  }
}
