import 'package:flutter/material.dart';
import 'router.dart';
import 'package:provider/provider.dart';
import 'data/api_client.dart';
import 'data/auth_api.dart';
import 'data/file_api.dart';
import 'data/cache_store.dart';
import 'data/cached_repositories.dart';
import 'data/connection_status.dart';
import 'data/token_store.dart';
import 'data/http_clothing_repository.dart';
import 'data/http_outfit_repository.dart';
import 'data/http_profile_repository.dart';
import 'models/wardrobe_model.dart';
import 'models/outfits_model.dart';
import 'models/profile_model.dart';

// Эмулятор: 10.0.2.2; телефон: --dart-define=API_BASE_URL=http://IP_НОУТБУКА:8080
const apiBase = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:8080');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final tokens = TokenStore();
  final loggedIn = await tokens.read() != null;
  router = createRouter(loggedIn ? '/wardrobe' : '/login');
  final sessionVersion = ValueNotifier<int>(0);
  final connection = ConnectionStatus();
  final cache = CacheStore(tokens, apiBase);
  final api = ApiClient(apiBase, tokens, onUnauthorized: () {
    router.go('/login');
    connection.online();
    sessionVersion.value++;
  });
  final auth = AuthApi(api, onSessionChanged: () {
    connection.online();
    sessionVersion.value++;
  });
  runApp(MultiProvider(
    providers: [
      Provider<ApiClient>.value(value: api),
      Provider<CacheStore>.value(value: cache),
      ChangeNotifierProvider<ConnectionStatus>.value(value: connection),
      Provider<AuthApi>.value(value: auth),
      Provider<FileApi>(create: (_) => FileApi(api)),
    ],
    // При смене аккаунта создаём новые модели: данные прошлого пользователя
    // не должны оставаться в памяти нового сеанса.
    child: ValueListenableBuilder<int>(
      valueListenable: sessionVersion,
      builder: (_, version, _) => MultiProvider(
        key: ValueKey(version),
        providers: [
          ChangeNotifierProvider(create: (_) => WardrobeModel(CachedClothingRepository(HttpClothingRepository(api), cache, connection))..load()),
          ChangeNotifierProvider(create: (_) => OutfitsModel(CachedOutfitRepository(HttpOutfitRepository(api), cache, connection))..load()),
          ChangeNotifierProvider(create: (_) => ProfileModel(CachedProfileRepository(HttpProfileRepository(api), cache, connection))..load()),
        ],
        child: const MyApp(),
      ),
    ),
  ));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'StyleMatch',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF52634F)),
      textTheme: const TextTheme(
        titleLarge: TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    routerConfig: router,
  );
}
