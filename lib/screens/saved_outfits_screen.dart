import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/outfits_model.dart';
import '../models/wardrobe_model.dart';
import '../widgets/outfit_card.dart';
import '../widgets/collection_badges.dart';
import '../widgets/confirm_delete.dart';
import '../widgets/data_view.dart';

class SavedOutfitsScreen extends StatelessWidget {
  const SavedOutfitsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final model = context.watch<OutfitsModel>();
    final wardrobe = context.watch<WardrobeModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('Сохранённые образы'), actions: [
        IconButton(tooltip: 'Обновить', onPressed: () {
          context.read<OutfitsModel>().load();
          context.read<WardrobeModel>().load();
        }, icon: const Icon(Icons.refresh)),
        const CollectionBadges(),
      ]),
      body: DataView(
        isLoading: model.isLoading || wardrobe.isLoading,
        error: model.error ?? wardrobe.error,
        onRetry: () {
          context.read<OutfitsModel>().load();
          context.read<WardrobeModel>().load();
        },
        builder: (_) => model.items.isEmpty
          ? const Center(child: Text('Нет сохранённых образов. Откройте «Подбор».'))
          : ListView.separated(
              padding: const EdgeInsets.all(16), itemCount: model.count,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final outfit = model.items[index];
                return Dismissible(
                  key: ValueKey(outfit.id), direction: DismissDirection.endToStart,
                  background: Container(alignment: Alignment.centerRight,
                    padding: const EdgeInsets.all(16),
                    color: Theme.of(context).colorScheme.errorContainer,
                    child: const Icon(Icons.delete_outline)),
                  confirmDismiss: (_) async {
                    if (!await confirmDelete(context, outfit.name) || !context.mounted) return false;
                    final error = await context.read<OutfitsModel>().remove(outfit.id);
                    if (!context.mounted) return false;
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(error ?? 'Образ удалён')));
                    return error == null;
                  },
                  child: OutfitCard(outfit: outfit,
                    onTap: () => context.push('/outfits/${outfit.id}')),
                );
              },
            ),
      ),
    );
  }
}
