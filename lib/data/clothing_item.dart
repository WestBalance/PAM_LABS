class ClothingItem {
  final int id;
  final String name;
  final String category;
  final String color;
  final String season;
  final String style;
  final double minTemperature;
  final double maxTemperature;
  final int? colorArgb;

  const ClothingItem(this.id, this.name, this.category, this.color, this.season,
      this.style, {this.minTemperature = -10, this.maxTemperature = 40,
      this.colorArgb});

  ClothingItem copyWith({int? id}) => ClothingItem(
    id ?? this.id, name, category, color, season, style,
    minTemperature: minTemperature, maxTemperature: maxTemperature,
    colorArgb: colorArgb,
  );
}
