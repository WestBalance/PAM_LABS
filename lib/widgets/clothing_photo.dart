import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/api_client.dart';
import '../data/cache_store.dart';
import '../data/connection_status.dart';

class ClothingPhoto extends StatefulWidget {
  final String? imageUrl;
  final double size;
  const ClothingPhoto({super.key, required this.imageUrl, this.size = 80});
  @override
  State<ClothingPhoto> createState() => _ClothingPhotoState();
}

class _ClothingPhotoState extends State<ClothingPhoto> {
  Future<Uint8List?>? _photo;
  String? _requestedUrl;
  int? _revision;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final revision = context.watch<ConnectionStatus>().revision;
    if (_requestedUrl != widget.imageUrl || _revision != revision) {
      _requestedUrl = widget.imageUrl;
      _revision = revision;
      _photo = widget.imageUrl == null ? null
        : context.read<CacheStore>().photo(widget.imageUrl!, context.read<ApiClient>());
    }
  }

  @override
  void didUpdateWidget(covariant ClothingPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) {
      _requestedUrl = widget.imageUrl;
      _photo = widget.imageUrl == null ? null
        : context.read<CacheStore>().photo(widget.imageUrl!, context.read<ApiClient>());
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget placeholder(IconData icon) => Icon(icon, size: widget.size,
      color: Theme.of(context).colorScheme.primary);
    if (widget.imageUrl == null) return placeholder(Icons.checkroom_outlined);
    return FutureBuilder<Uint8List?>(future: _photo, builder: (_, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return SizedBox(width: widget.size, height: widget.size,
          child: const Center(child: CircularProgressIndicator()));
      }
      if (snapshot.data == null) return placeholder(Icons.broken_image_outlined);
      return Image.memory(snapshot.data!, width: widget.size, height: widget.size,
        fit: BoxFit.cover, errorBuilder: (_, _, _) => placeholder(Icons.broken_image_outlined));
    });
  }
}
