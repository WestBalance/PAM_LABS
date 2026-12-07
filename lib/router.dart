import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'screens/login_screen.dart';
import 'screens/wardrobe_screen.dart';
import 'screens/item_details_screen.dart';
import 'screens/item_form_screen.dart';
import 'screens/generator_screen.dart';
import 'screens/outfit_result_screen.dart';
import 'screens/saved_outfits_screen.dart';
import 'screens/profile_screen.dart';
import 'widgets/app_shell.dart';

// Router создаётся один раз. После изменения карты нужен hot restart.
late final GoRouter router;

GoRouter createRouter(String initialLocation) => GoRouter(
  initialLocation: initialLocation,
  errorBuilder: (context, state) => Scaffold(
    appBar: AppBar(title: const Text('Страница не найдена')),
    body: Center(
      child: TextButton(
        onPressed: () => context.go('/wardrobe'),
        child: const Text('В гардероб'),
      ),
    ),
  ),
  routes: [
    // Вход находится вне shell: у него нет нижней панели.
    GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
    StatefulShellRoute.indexedStack(
      builder: (_, _, navigationShell) =>
          AppShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/wardrobe',
            builder: (_, _) => const WardrobeScreen(),
            routes: [
              // Фиксированный new должен идти раньше переменного :id.
              GoRoute(path: 'new', builder: (_, _) => const ItemFormScreen()),
              GoRoute(
                path: ':id',
                // Для некорректного адреса экран покажет «не найдено».
                builder: (_, state) => ItemDetailsScreen(
                  id: int.tryParse(state.pathParameters['id']!) ?? -1,
                ),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (_, state) => ItemFormScreen(
                      id: int.tryParse(state.pathParameters['id']!) ?? -1,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/generator',
            builder: (_, _) => const GeneratorScreen(),
            routes: [
              GoRoute(
                path: 'result/:id',
                builder: (_, state) => OutfitResultScreen(
                  id: int.tryParse(state.pathParameters['id']!) ?? -1,
                ),
              ),
            ],
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/outfits',
            builder: (_, _) => const SavedOutfitsScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, state) => OutfitResultScreen(
                  id: int.tryParse(state.pathParameters['id']!) ?? -1,
                ),
              ),
            ],
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
        ]),
      ],
    ),
  ],
);
