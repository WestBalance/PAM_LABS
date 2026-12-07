import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../data/connection_status.dart';

class AppShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  const AppShell({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    final connection = context.watch<ConnectionStatus>();
    return Scaffold(
    body: SafeArea(top: connection.isOffline, bottom: false, child: Column(children: [
      if (connection.isOffline)
        Material(color: Theme.of(context).colorScheme.secondaryContainer,
          child: Padding(padding: const EdgeInsets.all(12), child: Row(children: [
            const Icon(Icons.cloud_off_outlined),
            const SizedBox(width: 8),
            Expanded(child: Text(connection.usingCache
              ? 'Офлайн: сохранённые данные. Изменения требуют подключения к серверу.'
              : 'Нет связи с сервером. Обновите данные после подключения.')),
          ]))),
      Expanded(child: navigationShell),
    ])),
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
}
