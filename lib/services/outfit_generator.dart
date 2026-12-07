import 'dart:math' as math;
import '../data/clothing_item.dart';
import '../data/clothing_options.dart';
import '../data/outfit.dart';
import '../data/result.dart';

// Простой, объяснимый подбор. Сеть и случайность здесь не используются.
Result<Outfit> generateOutfit(List<ClothingItem> wardrobe, {
  required String season, required String occasion, double? temperature,
}) {
  final suitable = wardrobe.where((item) {
    final fitsSeason = item.season == 'Всесезонный' ||
        item.season.toLowerCase().contains(season.toLowerCase());
    final fitsTemperature = temperature == null ||
        (temperature >= item.minTemperature && temperature <= item.maxTemperature);
    return fitsSeason && fitsTemperature;
  }).toList();
  final tops = suitable.where((item) => item.category == 'Верх');
  final bottoms = suitable.where((item) => item.category == 'Низ');
  final shoes = suitable.where((item) => item.category == 'Обувь');
  final dresses = suitable.where((item) => item.category == 'Платье');
  final combinations = <List<ClothingItem>>[
    for (final top in tops)
      for (final bottom in bottoms)
        for (final shoe in shoes) [top, bottom, shoe],
    for (final dress in dresses)
      for (final shoe in shoes) [dress, shoe],
  ];

  List<ClothingItem>? best;
  var bestScore = -1;
  for (final items in combinations) {
    final score = _score(items, occasion);
    if (score > bestScore) {
      best = items;
      bestScore = score;
    }
  }
  if (best == null) {
    return const Err('Нет подходящего образа. Нужны верх, низ и обувь '
        'или платье и обувь для выбранных сезона и температуры. '
        'Попробуйте другие условия или добавьте вещи.');
  }
  return Ok(Outfit(0, '$occasion · $season', occasion, season,
      temperature == null ? 'Без учёта температуры' : '$temperature °C', best));
}

int _score(List<ClothingItem> items, String occasion) {
  final styles = items.map((item) => item.style).toSet();
  // Деловые и спортивные вещи не объединяем в одну комбинацию.
  if (styles.contains('Деловой') && styles.contains('Спортивный')) return -1;
  var score = styles.length == 1 ? 6 : 2;
  for (var i = 0; i < items.length; i++) {
    if (occasion == 'Работа' && items[i].style == 'Деловой') score += 2;
    if (occasion == 'Прогулка' && items[i].style == 'Повседневный') score += 2;
    for (var j = i + 1; j < items.length; j++) {
      final a = _hsv(items[i]);
      final b = _hsv(items[j]);
      // Малонасыщенный цвет сочетается с любым; близкие и дополнительные
      // оттенки получают больше баллов. Несовместимые пары отбрасываем.
      if (a.$2 < 0.25 || b.$2 < 0.25) { score += 3; continue; }
      final distance = (a.$1 - b.$1).abs();
      final angle = math.min(distance, 360 - distance);
      if (angle <= 60 || angle >= 150) { score += 2; }
      else { return -1; }
    }
  }
  return score;
}

// HSV вычисляется из цвета вещи, включая цвет из пользовательской палитры.
(double, double) _hsv(ClothingItem item) {
  final rgb = item.colorArgb ?? clothingColors[item.color] ?? 0xFF808080;
  final r = ((rgb >> 16) & 255) / 255;
  final g = ((rgb >> 8) & 255) / 255;
  final b = (rgb & 255) / 255;
  final max = math.max(r, math.max(g, b));
  final min = math.min(r, math.min(g, b));
  final delta = max - min;
  if (delta == 0) return (0, 0);
  double hue;
  if (max == r) { hue = 60 * (((g - b) / delta) % 6); }
  else if (max == g) { hue = 60 * ((b - r) / delta + 2); }
  else { hue = 60 * ((r - g) / delta + 4); }
  return ((hue + 360) % 360, delta / max);
}
