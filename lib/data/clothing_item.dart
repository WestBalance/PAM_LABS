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
  final String? imageUrl;

  const ClothingItem(this.id, this.name, this.category, this.color, this.season,
      this.style, {this.minTemperature = -10, this.maxTemperature = 40,
      this.colorArgb, this.imageUrl});

  ClothingItem copyWith({int? id}) => ClothingItem(
    id ?? this.id, name, category, color, season, style,
    minTemperature: minTemperature, maxTemperature: maxTemperature,
    colorArgb: colorArgb, imageUrl: imageUrl,
  );

  factory ClothingItem.fromJson(Map<String, dynamic> json) => ClothingItem(
    json['id'] as int, json['name'] as String, json['category'] as String,
    json['color'] as String, json['season'] as String, json['style'] as String,
    minTemperature: (json['minTemperature'] as num).toDouble(),
    maxTemperature: (json['maxTemperature'] as num).toDouble(),
    colorArgb: json['colorArgb'] as int?, imageUrl: json['imageUrl'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'name': name, 'category': category, 'color': color, 'season': season,
    'style': style, 'minTemperature': minTemperature,
    'maxTemperature': maxTemperature, 'colorArgb': colorArgb, 'imageUrl': imageUrl,
  };
}
