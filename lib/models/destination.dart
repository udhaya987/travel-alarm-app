enum DestinationCategory { home, work, college, transit, favourite, custom }

class Destination {
  const Destination({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.latitude,
    required this.longitude,
    this.category = DestinationCategory.custom,
    this.isFavourite = false,
  });

  final String id;
  final String name;
  final String subtitle;
  final double latitude;
  final double longitude;
  final DestinationCategory category;
  final bool isFavourite;

  Destination copyWith({
    String? id,
    String? name,
    String? subtitle,
    double? latitude,
    double? longitude,
    DestinationCategory? category,
    bool? isFavourite,
  }) {
    return Destination(
      id: id ?? this.id,
      name: name ?? this.name,
      subtitle: subtitle ?? this.subtitle,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      category: category ?? this.category,
      isFavourite: isFavourite ?? this.isFavourite,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'subtitle': subtitle,
        'latitude': latitude,
        'longitude': longitude,
        'category': category.name,
        'isFavourite': isFavourite,
      };

  factory Destination.fromJson(Map<String, dynamic> json) => Destination(
        id: (json['id'] as String?) ?? '${json['latitude']}_${json['longitude']}',
        name: (json['name'] as String?) ?? 'Selected Destination',
        subtitle: (json['subtitle'] as String?) ?? '',
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        category: DestinationCategory.values.firstWhere(
          (e) => e.name == json['category'],
          orElse: () => DestinationCategory.custom,
        ),
        isFavourite: (json['isFavourite'] as bool?) ?? false,
      );
}
