import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../data/mock_data.dart';
import '../widgets/detail_row.dart';

class GeneratorScreen extends StatefulWidget {
  const GeneratorScreen({super.key});

  @override
  State<GeneratorScreen> createState() => _GeneratorScreenState();
}

class _GeneratorScreenState extends State<GeneratorScreen> {
  final _formKey = GlobalKey<FormState>();
  String? _occasion;
  String? _season;
  bool _useWeather = true;

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Условия приняты: $_occasion, $_season, '
          '${_useWeather ? 'с учётом погоды' : 'без учёта погоды'}. '
          'Открыт готовый пример.'),
    ));
    // Выбор валидируется локально; алгоритм подбора появится позже.
    context.push('/generator/result/${mockOutfits.first.id}');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Генератор образа')),
    body: Form(
      key: _formKey,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Text('Что надеть сегодня?', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        const Text('Выберите повод и сезон. Результат пока демонстрационный.'),
        const SizedBox(height: 16),
        const Card(child: Column(children: [
          DetailRow(label: 'Город', value: 'Кишинёв'),
          DetailRow(label: 'Погода', value: '+24 °C · ясно'),
          DetailRow(label: 'Источник', value: 'Демонстрационные данные'),
        ])),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          initialValue: _occasion,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Повод'),
          items: [for (final value in ['Прогулка', 'Работа', 'Ужин', 'Встреча с друзьями', 'Путешествие'])
            DropdownMenuItem(value: value, child: Text(value))],
          onChanged: (value) => _occasion = value,
          validator: (value) => value == null ? 'Выберите повод' : null,
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          initialValue: _season,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Сезон'),
          items: [for (final value in ['Лето', 'Осень', 'Зима', 'Весна'])
            DropdownMenuItem(value: value, child: Text(value))],
          onChanged: (value) => _season = value,
          validator: (value) => value == null ? 'Выберите сезон' : null,
        ),
        const SizedBox(height: 16),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Учитывать погоду'),
          subtitle: const Text('Погода и результат пока фиксированные'),
          value: _useWeather,
          onChanged: (value) => setState(() => _useWeather = value),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _submit,
          icon: const Icon(Icons.auto_awesome),
          label: const Text('Подобрать образ'),
        ),
      ]),
    ),
  );
}
