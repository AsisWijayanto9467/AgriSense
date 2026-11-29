class ScanResult {
  final String id;
  final String mode;
  final String imageBase64;
  final String plantName;
  final String scientificName;
  final String description;         // Deskripsi tanaman (kedua mode)
  final String primaryFinding;
  final String findingDescription;  // Deskripsi penyakit/kondisi (mode disease)
  final String severity;
  final int confidence;
  final List<String> visualIndicators;
  final List<String> recommendedSteps;
  final String rawResponse;
  final DateTime createdAt;

  ScanResult({
    required this.id,
    required this.mode,
    required this.imageBase64,
    required this.plantName,
    required this.scientificName,
    this.description = '',
    required this.primaryFinding,
    this.findingDescription = '',
    required this.severity,
    required this.confidence,
    required this.visualIndicators,
    required this.recommendedSteps,
    required this.rawResponse,
    required this.createdAt,
  });

  factory ScanResult.fromMap(String id, Map<String, dynamic> map) {
    return ScanResult(
      id: id,
      mode: map['mode'] ?? 'disease',
      imageBase64: map['imageBase64'] ?? '',
      plantName: map['plantName'] ?? 'Unknown',
      scientificName: map['scientificName'] ?? '',
      description: map['description'] ?? '',
      primaryFinding: map['primaryFinding'] ?? 'No finding',
      findingDescription: map['findingDescription'] ?? '',
      severity: map['severity'] ?? 'Healthy',
      confidence: (map['confidence'] as num?)?.toInt() ?? 0,
      visualIndicators: List<String>.from(map['visualIndicators'] ?? []),
      recommendedSteps: List<String>.from(map['recommendedSteps'] ?? []),
      rawResponse: map['rawResponse'] ?? '',
      createdAt: (map['createdAt'] as dynamic)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'mode': mode,
        'imageBase64': imageBase64,
        'plantName': plantName,
        'scientificName': scientificName,
        'description': description,
        'primaryFinding': primaryFinding,
        'findingDescription': findingDescription,
        'severity': severity,
        'confidence': confidence,
        'visualIndicators': visualIndicators,
        'recommendedSteps': recommendedSteps,
        'rawResponse': rawResponse,
        'createdAt': createdAt,
      };
}