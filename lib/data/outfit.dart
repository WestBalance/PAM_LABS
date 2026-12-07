import 'clothing_item.dart';

class Outfit {
  final int id;
  final String name;
  final String occasion;
  final String season;
  final String weather;
  final List<ClothingItem> items;

  Outfit(this.id, this.name, this.occasion, this.season, this.weather,
      List<ClothingItem> items) : items = List.unmodifiable(items);

  Outfit copyWith({int? id}) => Outfit(
    id ?? this.id, name, occasion, season, weather, items,
  );

  // В образе сохранены ссылки по id: берём свежие вещи из общего гардероба.
  // Отредактированная вещь обновится, удалённая перестанет отображаться.
  List<ClothingItem> resolveItems(List<ClothingItem> wardrobe) => [
    for (final saved in items)
      for (final actual in wardrobe)
        if (saved.id == actual.id) actual,
  ];

  factory Outfit.fromJson(Map<String, dynamic> json) => Outfit(
    json['id'] as int, json['name'] as String, json['occasion'] as String,
    json['season'] as String, json['weather'] as String,
    (json['items'] as List).map((item) => ClothingItem.fromJson(
      item as Map<String, dynamic>)).toList(),
  );

  Map<String, dynamic> toJson() => {
    'name': name, 'occasion': occasion, 'season': season, 'weather': weather,
    // Связь передаём идентификаторами, а не копиями характеристик вещей.
    'itemIds': items.map((item) => item.id).toList(),
  };
}
