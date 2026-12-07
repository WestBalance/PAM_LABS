import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../data/clothing_options.dart';
import '../models/wardrobe_model.dart';
import '../widgets/clothing_card.dart';
import '../widgets/collection_badges.dart';
import '../widgets/confirm_delete.dart';
import '../widgets/data_view.dart';

class WardrobeScreen extends StatefulWidget {
  const WardrobeScreen({super.key});
  @override
  State<WardrobeScreen> createState() => _WardrobeScreenState();
}

class _WardrobeScreenState extends State<WardrobeScreen> {
  String _query = '';
  String? _category;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<WardrobeModel>();
    final visible = model.items.where((item) =>
      (_category == null || item.category == _category) &&
      item.name.toLowerCase().contains(_query.toLowerCase())).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Мой гардероб'), actions: [
        IconButton(tooltip: 'Обновить',
          onPressed: model.isLoading ? null : () => context.read<WardrobeModel>().load(),
          icon: const Icon(Icons.refresh)),
        const CollectionBadges(),
      ]),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Добавить вещь',
        onPressed: () => context.push('/wardrobe/new'),
        child: const Icon(Icons.add),
      ),
      body: DataView(
        isLoading: model.isLoading, error: model.error,
        onRetry: () => context.read<WardrobeModel>().load(),
        builder: (_) => ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          itemCount: visible.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                TextField(
                  onChanged: (value) => setState(() => _query = value),
                  decoration: const InputDecoration(labelText: 'Поиск вещей',
                    prefixIcon: Icon(Icons.search), border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                Wrap(spacing: 8, children: [
                  FilterChip(label: const Text('Все'), selected: _category == null,
                    onSelected: (_) => setState(() => _category = null)),
                  for (final category in clothingCategories)
                    FilterChip(label: Text(category), selected: _category == category,
                      onSelected: (_) => setState(() => _category = category)),
                ]),
                const SizedBox(height: 12),
                Text(visible.isEmpty ? 'Вещей пока нет. Добавьте вещь или измените фильтр.'
                    : 'Найдено: ${visible.length}'),
              ]);
            }
            final item = visible[index - 1];
            return Dismissible(
              key: ValueKey(item.id),
              direction: DismissDirection.endToStart,
              background: Container(alignment: Alignment.centerRight,
                padding: const EdgeInsets.all(16),
                color: Theme.of(context).colorScheme.errorContainer,
                child: const Icon(Icons.delete_outline)),
              confirmDismiss: (_) async {
                if (!await confirmDelete(context, item.name) || !context.mounted) return false;
                final error = await context.read<WardrobeModel>().remove(item.id);
                if (!context.mounted) return false;
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(error ?? 'Вещь удалена')));
                return error == null;
              },
              child: ClothingCard(item: item,
                onTap: () => context.push('/wardrobe/${item.id}')),
            );
          },
        ),
      ),
    );
  }
}
