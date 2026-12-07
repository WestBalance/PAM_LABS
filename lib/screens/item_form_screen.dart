import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../data/clothing_item.dart';
import '../data/file_api.dart';
import '../data/result.dart';
import '../widgets/clothing_photo.dart';
import 'package:image_picker/image_picker.dart';
import '../data/clothing_options.dart';
import '../models/wardrobe_model.dart';
import '../widgets/color_picker_field.dart';
import '../widgets/data_view.dart';

class ItemFormScreen extends StatefulWidget {
  final int? id;
  const ItemFormScreen({super.key, this.id});
  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _minCtrl = TextEditingController();
  final _maxCtrl = TextEditingController();
  String? _category;
  int? _colorArgb;
  String? _season;
  String? _style;
  bool _initialized = false;
  bool _saving = false;
  bool _uploading = false;
  String? _imageUrl;

  void _initialize(WardrobeModel model) {
    // Инициализируем только один раз после загрузки, включая прямой deep-link.
    // Повторные уведомления модели не должны стирать уже введённые поля.
    if (_initialized || model.isLoading || model.error != null) return;
    final item = widget.id == null ? null : model.byId(widget.id!);
    if (widget.id != null && item == null) return;
    _initialized = true;
    _nameCtrl.text = item?.name ?? '';
    _imageUrl = item?.imageUrl;
    _category = item?.category;
    _colorArgb = item == null ? null : item.colorArgb ?? clothingColors[item.color];
    _season = item?.season;
    _style = item?.style;
    _minCtrl.text = item?.minTemperature.toString() ?? '';
    _maxCtrl.text = item?.maxTemperature.toString() ?? '';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _minCtrl.dispose();
    _maxCtrl.dispose();
    super.dispose();
  }

  String? _requiredChoice(String? value) => value == null ? 'Выберите значение' : null;
  double? _number(String value) => double.tryParse(value.trim().replaceAll(',', '.'));
  String? _temperatureValidator(String? value) {
    final number = _number(value ?? '');
    if (number == null || !number.isFinite) return 'Введите температуру числом';
    if (number < -30 || number > 45) return 'Допустимо от −30 до +45 °C';
    return null;
  }

  Future<void> _save() async {
    if (_saving || _uploading || !_formKey.currentState!.validate()) return;
    final colorName = clothingColors.entries
        .where((entry) => entry.value == _colorArgb).firstOrNull?.key
        ?? '#${_colorArgb!.toRadixString(16).substring(2).toUpperCase()}';
    final draft = ClothingItem(widget.id ?? 0, _nameCtrl.text.trim(), _category!,
      colorName, _season!, _style!, minTemperature: _number(_minCtrl.text)!,
      maxTemperature: _number(_maxCtrl.text)!, colorArgb: _colorArgb, imageUrl: _imageUrl);
    setState(() => _saving = true);
    final model = context.read<WardrobeModel>();
    final error = widget.id == null ? await model.add(draft) : await model.update(draft);
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(error ?? 'Сохранено: ${draft.name}')));
    if (error == null) context.pop();
    // При Err остаёмся на форме: введённые данные не теряются.
  }

  Future<void> _pickPhoto() async {
    if (_uploading || _saving) return;
    setState(() => _uploading = true);
    try {
      final photo = await ImagePicker().pickImage(source: ImageSource.gallery,
        maxWidth: 2048, maxHeight: 2048, imageQuality: 85);
      if (photo == null || !mounted) return;
      final result = await context.read<FileApi>().upload(photo.path);
      if (!mounted) return;
      switch (result) {
        case Ok(:final value): setState(() => _imageUrl = value);
        case Err(:final msg):
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    } on PlatformException {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось открыть галерею')));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Widget _choice(String label, String? value, List<String> options,
      ValueChanged<String?> onChanged) => DropdownButtonFormField<String>(
    initialValue: value, isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [for (final option in options)
      DropdownMenuItem(value: option, child: Text(option))],
    onChanged: onChanged, validator: _requiredChoice,
  );

  @override
  Widget build(BuildContext context) {
    final model = context.watch<WardrobeModel>();
    _initialize(model);
    final needsItems = widget.id != null && model.needsItem(widget.id!);
    if (needsItems && !model.isLoading && model.error == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<WardrobeModel>().ensureItems([widget.id!]);
      });
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.id == null ? 'Добавление вещи' : 'Редактирование вещи')),
      body: DataView(
        isLoading: model.isLoading || (needsItems && model.error == null), error: model.error,
        onRetry: () => context.read<WardrobeModel>().load(),
        builder: (_) => widget.id != null && model.byId(widget.id!) == null
          ? const Center(child: Text('Вещь не существует'))
          : AbsorbPointer(absorbing: _saving, child: Form(
              key: _formKey,
              child: ListView(padding: const EdgeInsets.all(16), children: [
                Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
                  ClothingPhoto(imageUrl: _imageUrl, size: 96),
                  TextButton.icon(
                    onPressed: _uploading || _saving ? null : _pickPhoto,
                    icon: const Icon(Icons.photo_library_outlined),
                    label: Text(_uploading ? 'Загрузка…' : 'Выбрать фото'),
                  ),
                  if (_imageUrl != null)
                    TextButton(onPressed: _uploading || _saving ? null
                      : () => setState(() => _imageUrl = null), child: const Text('Убрать фото')),
                ]))),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameCtrl, textInputAction: TextInputAction.next,
                  inputFormatters: [LengthLimitingTextInputFormatter(80)],
                  decoration: const InputDecoration(labelText: 'Название', border: OutlineInputBorder()),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return 'Введите название вещи';
                    if (value.trim().length < 2) return 'Название должно содержать минимум 2 символа';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                _choice('Категория', _category, clothingCategories, (value) => _category = value),
                const SizedBox(height: 16),
                ColorPickerField(initialColor: _colorArgb, onChanged: (value) => _colorArgb = value),
                const SizedBox(height: 16),
                _choice('Сезон', _season, clothingSeasons, (value) => _season = value),
                const SizedBox(height: 16),
                _choice('Стиль', _style, clothingStyles, (value) => _style = value),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _minCtrl,
                  keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,\-]'))],
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Минимальная температура, °C'),
                  validator: _temperatureValidator,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _maxCtrl,
                  keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,\-]'))],
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(labelText: 'Максимальная температура, °C'),
                  validator: (value) {
                    final error = _temperatureValidator(value);
                    if (error != null) return error;
                    final min = _number(_minCtrl.text);
                    if (min != null && _number(value!)! < min) return 'Максимум не может быть меньше минимума';
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                FilledButton(onPressed: _saving || _uploading ? null : _save,
                  child: Text(_saving ? 'Сохранение…' : 'Сохранить')),
              ]),
            )),
      ),
    );
  }
}
