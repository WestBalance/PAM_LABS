import 'package:flutter/material.dart';
import '../data/clothing_options.dart';

class ColorPickerField extends FormField<int> {
  ColorPickerField({super.key, int? initialColor, required ValueChanged<int> onChanged})
    : super(
      initialValue: initialColor,
      validator: (value) => value == null ? 'Выберите цвет' : null,
      builder: (state) {
        final context = state.context;
        final scheme = Theme.of(context).colorScheme;
        Widget swatch(String name, int argb) {
          final selected = state.value == argb;
          final color = Color(argb);
          return Tooltip(message: name, child: Semantics(
            label: name, selected: selected, button: true,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () { state.didChange(argb); onChanged(argb); },
              child: Container(
                width: 44, height: 44,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle,
                  border: Border.all(color: selected ? scheme.primary : scheme.outline,
                    width: selected ? 3 : 1)),
                child: selected ? Icon(Icons.check,
                  color: ThemeData.estimateBrightnessForColor(color) == Brightness.dark
                    ? Colors.white : Colors.black) : null,
              ),
            ),
          ));
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Цвет'),
          const SizedBox(height: 8),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final entry in clothingColors.entries) swatch(entry.key, entry.value),
            if (state.value != null && !clothingColors.containsValue(state.value))
              swatch('Свой цвет', state.value!),
          ]),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.palette_outlined), label: const Text('Палитра'),
            onPressed: () async {
              final value = await _openPalette(context, state.value ?? scheme.primary.toARGB32());
              if (value == null || !state.mounted) return;
              state.didChange(value);
              onChanged(value);
            },
          ),
          if (state.hasError)
            Text(state.errorText!, style: TextStyle(color: scheme.error)),
        ]);
      },
    );
}

Future<int?> _openPalette(BuildContext context, int initialColor) {
  var hsv = HSVColor.fromColor(Color(initialColor));
  return showDialog<int>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      // Состояние палитры локальное: в Provider оно не требуется.
      builder: (context, setDialogState) => AlertDialog(
        title: const Text('Выберите цвет и тон'),
        scrollable: true,
        content: SizedBox(width: 300, child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(height: 64, width: double.infinity, color: hsv.toColor()),
          const SizedBox(height: 16),
          const Text('Оттенок'),
          DecoratedBox(
            decoration: BoxDecoration(gradient: LinearGradient(colors: [
              for (var hue = 0; hue <= 360; hue += 60)
                HSVColor.fromAHSV(1, hue.toDouble(), 1, 1).toColor(),
            ])),
            child: Slider(value: hsv.hue, max: 360,
              onChanged: (value) => setDialogState(() => hsv = hsv.withHue(value))),
          ),
          const Text('Насыщенность'),
          Slider(value: hsv.saturation,
            onChanged: (value) => setDialogState(() => hsv = hsv.withSaturation(value))),
          const Text('Яркость'),
          Slider(value: hsv.value,
            onChanged: (value) => setDialogState(() => hsv = hsv.withValue(value))),
          Text('#${hsv.toColor().toARGB32().toRadixString(16).substring(2).toUpperCase()}'),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.of(dialogContext).pop(hsv.toColor().toARGB32()),
            child: const Text('Выбрать')),
        ],
      ),
    ),
  );
}
