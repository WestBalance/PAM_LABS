import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../data/clothing_options.dart';
import '../models/wardrobe_model.dart';
import '../models/outfits_model.dart';
import '../widgets/collection_badges.dart';
import '../widgets/data_view.dart';

class GeneratorScreen extends StatefulWidget {
  const GeneratorScreen({super.key});
  @override
  State<GeneratorScreen> createState() => _GeneratorScreenState();
}

class _GeneratorScreenState extends State<GeneratorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _temperatureCtrl = TextEditingController();
  String? _occasion;
  String? _season;
  bool _useWeather = true;

  @override
  void dispose() {
    _temperatureCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final error = context.read<OutfitsModel>().generate(
      context.read<WardrobeModel>().items,
      season: _season!, occasion: _occasion!,
      temperature: _useWeather
        ? double.parse(_temperatureCtrl.text.trim().replaceAll(',', '.')) : null,
    );
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    // id 0 — текущий, ещё не сохранённый образ в общей модели.
    context.push('/generator/result/0');
  }

  @override
  Widget build(BuildContext context) {
    final wardrobe = context.watch<WardrobeModel>();
    final outfits = context.watch<OutfitsModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('Подбор образа'),
        actions: const [CollectionBadges()]),
      body: DataView(
        isLoading: wardrobe.isLoading, error: wardrobe.error,
        onRetry: () => context.read<WardrobeModel>().load(),
        builder: (_) => Form(
          key: _formKey,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Text('Что надеть сегодня?', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            const Text('Подбор из вашего гардероба по сезону, температуре, цветам и стилю.'),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _occasion, isExpanded: true,
              decoration: const InputDecoration(labelText: 'Повод'),
              items: [for (final value in outfitOccasions)
                DropdownMenuItem(value: value, child: Text(value))],
              onChanged: (value) => _occasion = value,
              validator: (value) => value == null ? 'Выберите повод' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _season, isExpanded: true,
              decoration: const InputDecoration(labelText: 'Сезон'),
              items: [for (final value in outfitSeasons)
                DropdownMenuItem(value: value, child: Text(value))],
              onChanged: (value) => _season = value,
              validator: (value) => value == null ? 'Выберите сезон' : null,
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero, title: const Text('Учитывать температуру'),
              subtitle: const Text('Введите вручную — подключения к погодному сервису пока нет'),
              value: _useWeather, onChanged: (value) => setState(() => _useWeather = value),
            ),
            TextFormField(
              controller: _temperatureCtrl, enabled: _useWeather,
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,\-]'))],
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(labelText: 'Температура, °C', hintText: 'Например, 24'),
              validator: (value) {
                if (!_useWeather) return null;
                final number = double.tryParse((value ?? '').trim().replaceAll(',', '.'));
                if (number == null || !number.isFinite) return 'Введите температуру числом';
                if (number < -30 || number > 45) return 'Допустимо от −30 до +45 °C';
                return null;
              },
            ),
            const SizedBox(height: 24),
            FilledButton.icon(onPressed: _submit,
              icon: const Icon(Icons.auto_awesome), label: const Text('Подобрать образ')),
            if (outfits.current != null) ...[
              const SizedBox(height: 16),
              Card(child: ListTile(
                title: const Text('Текущий образ'), subtitle: Text(outfits.current!.name),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/generator/result/0'),
              )),
            ],
          ]),
        ),
      ),
    );
  }
}
