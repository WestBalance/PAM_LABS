import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AppShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  const AppShell({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: navigationShell,
    bottomNavigationBar: NavigationBar(
      selectedIndex: navigationShell.currentIndex,
      // Router сам хранит выбранную вкладку и её стек, ручной setState не нужен.
      onDestinationSelected: (index) => navigationShell.goBranch(index),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.checkroom_outlined), label: 'Гардероб'),
        NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), label: 'Подбор'),
        NavigationDestination(icon: Icon(Icons.bookmark_outline), label: 'Образы'),
        NavigationDestination(icon: Icon(Icons.person_outline), label: 'Профиль'),
      ],
    ),
  );
}
