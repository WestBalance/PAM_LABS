import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/wardrobe_model.dart';
import '../widgets/detail_row.dart';
import '../widgets/clothing_photo.dart';
import '../widgets/data_view.dart';
import '../widgets/collection_badges.dart';
import '../widgets/confirm_delete.dart';

class ItemDetailsScreen extends StatefulWidget {
  final int id;
  const ItemDetailsScreen({super.key, required this.id});
  @override
  State<ItemDetailsScreen> createState() => _ItemDetailsScreenState();
}

class _ItemDetailsScreenState extends State<ItemDetailsScreen> {
  bool _deleting = false;

  Future<void> _delete(String name) async {
    if (!await confirmDelete(context, name) || !mounted) return;
    setState(() => _deleting = true);
    final error = await context.read<WardrobeModel>().remove(widget.id);
    if (!mounted) return;
    setState(() => _deleting = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(error ?? 'Вещь удалена')));
    if (error == null) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<WardrobeModel>();
    final item = model.byId(widget.id);
    final needsItems = model.needsItem(widget.id);
    if (needsItems && !model.isLoading && model.error == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<WardrobeModel>().ensureItems([widget.id]);
      });
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Карточка вещи'),
        actions: const [CollectionBadges()]),
      body: DataView(
        isLoading: model.isLoading || (needsItems && model.error == null), error: model.error,
        onRetry: () => context.read<WardrobeModel>().load(),
        builder: (_) => item == null
          ? const Center(child: Text('Вещь не существует'))
          : ListView(padding: const EdgeInsets.all(16), children: [
              Card(child: Padding(padding: const EdgeInsets.all(32),
                child: ClothingPhoto(imageUrl: item.imageUrl, size: 192))),
              const SizedBox(height: 16),
              Text(item.name, style: Theme.of(context).textTheme.headlineSmall),
              Card(child: Column(children: [
                DetailRow(label: 'Категория', value: item.category),
                DetailRow(label: 'Цвет', value: item.color),
                DetailRow(label: 'Сезон', value: item.season),
                DetailRow(label: 'Стиль', value: item.style),
                DetailRow(label: 'Температура',
                  value: '${item.minTemperature}…${item.maxTemperature} °C'),
              ])),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _deleting ? null : () => context.push('/wardrobe/${item.id}/edit'),
                icon: const Icon(Icons.edit_outlined), label: const Text('Редактировать')),
              OutlinedButton.icon(
                onPressed: _deleting ? null : () => _delete(item.name),
                icon: const Icon(Icons.delete_outline),
                label: Text(_deleting ? 'Удаление…' : 'Удалить вещь')),
            ]),
      ),
    );
  }
}
