class Plant {
  final String id;
  final String userId;
  final String name;
  final String category;
  final int quantity;
  final String location;
  final String notes;
  final String? photoBase64;
  final String healthStatus;
  final String? conditionPhotoBase64; // Tambahan
  final String? conditionNote;        // Tambahan
  final DateTime plantedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Plant({
    required this.id,
    required this.userId,
    required this.name,
    required this.category,
    required this.quantity,
    required this.location,
    required this.notes,
    this.photoBase64,
    this.healthStatus = 'Healthy',
    this.conditionPhotoBase64,
    this.conditionNote,
    required this.plantedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  int get ageInDays => DateTime.now().difference(plantedAt).inDays;

  factory Plant.fromMap(String id, Map<String, dynamic> map) {
    return Plant(
      id: id,
      userId: map['userId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      category: map['category'] as String? ?? 'Other',
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      location: map['location'] as String? ?? '',
      notes: map['notes'] as String? ?? '',
      photoBase64: map['photoBase64'] as String?,
      healthStatus: map['healthStatus'] as String? ?? 'Healthy',
      conditionPhotoBase64: map['conditionPhotoBase64'] as String?,
      conditionNote: map['conditionNote'] as String?,
      plantedAt: (map['plantedAt'] as dynamic)?.toDate() ?? DateTime.now(),
      createdAt: (map['createdAt'] as dynamic)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as dynamic)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'name': name,
        'category': category,
        'quantity': quantity,
        'location': location,
        'notes': notes,
        'photoBase64': photoBase64,
        'healthStatus': healthStatus,
        'conditionPhotoBase64': conditionPhotoBase64,
        'conditionNote': conditionNote,
        'plantedAt': plantedAt,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
      };
}