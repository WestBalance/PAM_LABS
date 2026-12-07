import 'package:flutter/material.dart';

Future<bool> confirmDelete(BuildContext context, String name) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Удалить?'),
      content: Text('«$name» будет удалён из коллекции.'),
      actions: [
        TextButton(onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Отмена')),
        FilledButton(onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Удалить')),
      ],
    ),
  );
  return confirmed == true;
}
