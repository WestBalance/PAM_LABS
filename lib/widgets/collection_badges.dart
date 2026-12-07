import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/wardrobe_model.dart';
import '../models/outfits_model.dart';

class CollectionBadges extends StatelessWidget {
  const CollectionBadges({super.key});
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Consumer<WardrobeModel>(
      builder: (_, model, child) => Badge(label: Text('${model.count}'), child: child),
      child: const Icon(Icons.checkroom_outlined),
    ),
    const SizedBox(width: 24),
    Consumer<OutfitsModel>(
      builder: (_, model, child) => Badge(label: Text('${model.count}'), child: child),
      child: const Icon(Icons.bookmark_outline),
    ),
    const SizedBox(width: 20),
  ]);
}
