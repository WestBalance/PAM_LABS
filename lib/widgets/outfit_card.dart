import 'package:flutter/material.dart';
import '../data/outfit.dart';
import 'package:provider/provider.dart';
import '../models/wardrobe_model.dart';

class OutfitCard extends StatelessWidget {
  final Outfit outfit;
  final VoidCallback onTap;
  const OutfitCard({super.key, required this.outfit, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final wardrobe = context.watch<WardrobeModel>();
    // Не загруженная страница — не удалённая вещь. Не занижаем количество.
    final count = outfit.items.where((item) => !wardrobe.isMissing(item.id)).length;
    return Card(
      child: ListTile(
        leading: Icon(Icons.auto_awesome_outlined,
          color: Theme.of(context).colorScheme.primary),
        title: Text(outfit.name),
        subtitle: Text('${outfit.occasion} · ${outfit.season}\n${outfit.weather} · $count вещи'),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
