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
}
