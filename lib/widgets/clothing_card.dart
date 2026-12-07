import 'package:flutter/material.dart';
import '../data/clothing_item.dart';
import '../data/clothing_options.dart';

class ClothingCard extends StatelessWidget {
  final ClothingItem item;
  final VoidCallback? onTap;
  const ClothingCard({super.key, required this.item, this.onTap});
  //working card
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        isThreeLine: true,
        leading: CircleAvatar(
          backgroundColor: Color(
            item.colorArgb ??
                clothingColors[item.color] ??
                scheme.primaryContainer.toARGB32(),
          ),
          foregroundColor:
              ThemeData.estimateBrightnessForColor(
                    Color(
                      item.colorArgb ??
                          clothingColors[item.color] ??
                          scheme.primaryContainer.toARGB32(),
                    ),
                  ) ==
                  Brightness.dark
              ? Colors.white
              : Colors.black,
          child: const Icon(Icons.checkroom_outlined),
        ),
        title: Text(item.name),
        subtitle: Text(
          '${item.category} · ${item.color}\n${item.season} · ${item.style}',
        ),
        trailing: onTap == null ? null : const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
