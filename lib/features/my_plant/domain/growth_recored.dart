import 'package:cloud_firestore/cloud_firestore.dart';

class GrowthRecord {
  final String id;
  final String photoBase64;
  final String notes;
  final DateTime recordedAt;

  GrowthRecord({
    required this.id,
    required this.photoBase64,
    required this.notes,
    required this.recordedAt,
  });

  factory GrowthRecord.fromMap(String id, Map<String, dynamic> map) {
    return GrowthRecord(
      id: id,
      photoBase64: map['photoBase64'] ?? '',
      notes: map['notes'] ?? '',
      recordedAt: (map['recordedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
        'photoBase64': photoBase64,
        'notes': notes,
        'recordedAt': Timestamp.fromDate(recordedAt),
      };
}