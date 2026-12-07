import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/outfits_model.dart';
import '../models/wardrobe_model.dart';
import '../widgets/clothing_card.dart';
import '../widgets/detail_row.dart';
import '../widgets/data_view.dart';
import '../widgets/collection_badges.dart';
import '../widgets/confirm_delete.dart';

class OutfitResultScreen extends StatefulWidget {
  final int id;
  const OutfitResultScreen({super.key, required this.id});
  @override
  State<OutfitResultScreen> createState() => _OutfitResultScreenState();
}

class _OutfitResultScreenState extends State<OutfitResultScreen> {
  bool _busy = false;

  Future<void> _save() async {
    setState(() => _busy = true);
    final error = await context.read<OutfitsModel>().saveCurrent(
      context.read<WardrobeModel>().items,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(error ?? 'Образ сохранён')));
  }

  Future<void> _delete(int id, String name) async {
    if (!await confirmDelete(context, name) || !mounted) return;
    setState(() => _busy = true);
    final error = await context.read<OutfitsModel>().remove(id);
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(error ?? 'Образ удалён')));
    if (error == null) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<OutfitsModel>();
    final wardrobe = context.watch<WardrobeModel>();
    final outfit = widget.id == 0 ? model.current : model.byId(widget.id);
    final items = outfit?.resolveItems(wardrobe.items) ?? [];
    final neededIds = outfit?.items.map((item) => item.id).toList() ?? <int>[];
    final needsItems = neededIds.any(wardrobe.needsItem);
    if (needsItems && !wardrobe.isLoading && wardrobe.error == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<WardrobeModel>().ensureItems(neededIds);
      });
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Состав образа'), actions: const [CollectionBadges()]),
      body: DataView(
        isLoading: model.isLoading || wardrobe.isLoading || (needsItems && wardrobe.error == null),
        error: model.error ?? wardrobe.error,
        onRetry: () {
          context.read<OutfitsModel>().load();
          context.read<WardrobeModel>().load();
        },
        builder: (_) => outfit == null
          ? const Center(child: Text('Образ не существует. Выполните подбор заново.'))
          : ListView.separated(
              padding: const EdgeInsets.all(16), itemCount: items.length + 2,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(outfit.name, style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 12),
                    Card(child: Column(children: [
                      DetailRow(label: 'Повод', value: outfit.occasion),
                      DetailRow(label: 'Сезон', value: outfit.season),
                      DetailRow(label: 'Температура', value: outfit.weather),
                    ])),
                    if (items.length != outfit.items.length)
                      const Padding(padding: EdgeInsets.all(8),
                        child: Text('Часть вещей удалена из гардероба. Сформируйте новый образ.')),
                    Text('Вещи в образе', style: Theme.of(context).textTheme.titleLarge),
                  ]);
                }
                if (index == items.length + 1) {
                  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    if (widget.id == 0 && outfit.id == 0)
                      FilledButton.icon(
                        onPressed: _busy ? null : _save,
                        icon: const Icon(Icons.bookmark_outline),
                        label: Text(_busy ? 'Сохранение…' : 'Сохранить образ')),
                    if (outfit.id != 0)
                      OutlinedButton.icon(
                        onPressed: _busy ? null : () => _delete(outfit.id, outfit.name),
                        icon: const Icon(Icons.delete_outline),
                        label: Text(_busy ? 'Удаление…' : 'Удалить образ')),
                  ]);
                }
                final item = items[index - 1];
                return ClothingCard(key: ValueKey(item.id), item: item,
                  onTap: () => context.push('/wardrobe/${item.id}'));
              },
            ),
      ),
    );
  }
}
