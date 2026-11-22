import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../data/mock_data.dart';
import '../widgets/detail_row.dart';

class ItemDetailsScreen extends StatelessWidget {
  final int id;
  const ItemDetailsScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    final item = mockClothes.where((entry) => entry.id == id).firstOrNull;
    if (item == null) {
      return Scaffold(appBar: AppBar(title: const Text('Не найдено')),
        body: const Center(child: Text('Объект с таким id не найден')));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Карточка вещи')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Card(child: Padding(padding: const EdgeInsets.all(40), child: Icon(Icons.checkroom, size: 112, color: Theme.of(context).colorScheme.primary))),
          const SizedBox(height: 16),
          Text(item.name, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          Card(child: Column(children: [
            DetailRow(label: 'Категория', value: item.category),
            DetailRow(label: 'Цвет', value: item.color),
            DetailRow(label: 'Сезон', value: item.season),
            DetailRow(label: 'Стиль', value: item.style),
          ])),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => context.push('/wardrobe/${item.id}/edit'),
            icon: const Icon(Icons.edit_outlined), label: const Text('Редактировать'),
          ),
        ]),
      ),
    );
  }
}
