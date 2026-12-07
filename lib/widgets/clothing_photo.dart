import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/api_client.dart';

class ClothingPhoto extends StatelessWidget {
  final String? imageUrl;
  final double size;
  const ClothingPhoto({super.key, required this.imageUrl, this.size = 80});
  @override
  Widget build(BuildContext context) {
    if (imageUrl == null) return Icon(Icons.checkroom_outlined,
      size: size, color: Theme.of(context).colorScheme.primary);
    final api = context.watch<ApiClient>();
    return Image.network(api.uri(imageUrl!).toString(),
      width: size, height: size, fit: BoxFit.cover,
      loadingBuilder: (_, child, progress) => progress == null ? child
        : SizedBox(width: size, height: size,
            child: const Center(child: CircularProgressIndicator())),
      errorBuilder: (_, _, _) => Icon(Icons.broken_image_outlined,
        size: size, color: Theme.of(context).colorScheme.onSurfaceVariant),
    );
  }
}
