import 'package:flutter/material.dart';
import 'error_view.dart';

// Общие три состояния: загрузка, ошибка с повтором, содержимое.
class DataView extends StatelessWidget {
  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;
  final WidgetBuilder builder;
  const DataView({super.key, required this.isLoading, required this.error,
    required this.onRetry, required this.builder});

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Center(child: CircularProgressIndicator());
    if (error != null) return ErrorView(message: error!, onRetry: onRetry);
    return builder(context);
  }
}
