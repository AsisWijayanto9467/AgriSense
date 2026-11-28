class PlantSpecies {
  final int id;
  final String commonName;
  final List<String> scientificName;
  final String? family;
  final String? type;
  final String? cycle;
  final String? watering;
  final String? growthRate;
  final String? careLevel;
  final bool? droughtTolerant;
  final bool? thorny;
  final bool? indoor;
  final bool? tropical;
  final bool? poisonousToHumans;
  final bool? poisonousToPets;
  final String? description;
  final String? imageUrl;

  PlantSpecies({
    required this.id,
    required this.commonName,
    required this.scientificName,
    this.family,
    this.type,
    this.cycle,
    this.watering,
    this.growthRate,
    this.careLevel,
    this.droughtTolerant,
    this.thorny,
    this.indoor,
    this.tropical,
    this.poisonousToHumans,
    this.poisonousToPets,
    this.description,
    this.imageUrl,
  });

  factory PlantSpecies.fromMap(Map<String, dynamic> map) {
    String? img;
    if (map['default_image'] != null && map['default_image']['regular_url'] != null) {
      img = map['default_image']['regular_url'];
    }

    return PlantSpecies(
      id: map['id'] ?? 0,
      commonName: map['common_name'] ?? 'Unknown',
      scientificName: List<String>.from(map['scientific_name'] ?? []),
      family: map['family'],
      type: map['type'],
      cycle: map['cycle'],
      watering: map['watering'],
      growthRate: map['growth_rate'],
      careLevel: map['care_level'],
      droughtTolerant: map['drought_tolerant'],
      thorny: map['thorny'],
      indoor: map['indoor'],
      tropical: map['tropical'],
      poisonousToHumans: map['poisonous_to_humans'],
      poisonousToPets: map['poisonous_to_pets'],
      description: map['description'],
      imageUrl: img,
    );
  }
}