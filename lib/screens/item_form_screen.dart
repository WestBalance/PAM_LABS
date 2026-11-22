import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../data/mock_data.dart';

class ItemFormScreen extends StatefulWidget {
  final int? id;
  const ItemFormScreen({super.key, this.id});

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  ClothingItem? _item;
  String? _category;
  String? _color;
  String? _season;
  String? _style;

  @override
  void initState() {
    super.initState();
    _item = mockClothes.where((item) => item.id == widget.id).firstOrNull;
    _nameCtrl.text = _item?.name ?? '';
    _category = _item?.category;
    _color = _item?.color;
    _season = _item?.season;
    _style = _item?.style;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  String? _requiredChoice(String? value) =>
      value == null || value.isEmpty ? 'Выберите значение' : null;

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    // Контракт L3: подтверждаем ввод, но общий mock-список не меняем.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Сохранено: ${_nameCtrl.text.trim()} (демонстрация)')),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.id != null && _item == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Вещь не найдена')),
        body: const Center(child: Text('Проверьте id вещи в адресе')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.id == null
          ? 'Добавление вещи' : 'Редактирование вещи')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(children: [
                Icon(Icons.add_photo_alternate_outlined, size: 64,
                    color: Theme.of(context).colorScheme.primary),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Загрузка фото пока недоступна')),
                  ),
                  child: const Text('Добавить фото'),
                ),
              ]),
            )),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameCtrl,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.done,
              inputFormatters: [LengthLimitingTextInputFormatter(80)],
              decoration: const InputDecoration(
                labelText: 'Название', hintText: 'Например, льняная рубашка',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final name = value?.trim() ?? '';
                if (name.isEmpty) return 'Введите название вещи';
                if (name.length < 2) return 'Название должно содержать минимум 2 символа';
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _category,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Категория'),
              items: [for (final value in ['Верх', 'Низ', 'Верхняя одежда', 'Обувь', 'Аксессуары'])
                DropdownMenuItem(value: value, child: Text(value))],
              onChanged: (value) => _category = value,
              validator: _requiredChoice,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _color,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Цвет'),
              items: [for (final value in ['Молочный', 'Индиго', 'Серый', 'Коричневый', 'Белый', 'Бежевый', 'Песочный', 'Чёрный'])
                DropdownMenuItem(value: value, child: Text(value))],
              onChanged: (value) => _color = value,
              validator: _requiredChoice,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _season,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Сезон'),
              items: [for (final value in ['Лето', 'Осень', 'Зима', 'Весна', 'Весна / осень', 'Всесезонный'])
                DropdownMenuItem(value: value, child: Text(value))],
              onChanged: (value) => _season = value,
              validator: _requiredChoice,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _style,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Стиль'),
              items: [for (final value in ['Повседневный', 'Деловой', 'Классический', 'Спортивный'])
                DropdownMenuItem(value: value, child: Text(value))],
              onChanged: (value) => _style = value,
              validator: _requiredChoice,
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: const Text('Сохранить')),
          ],
        ),
      ),
    );
  }
}
