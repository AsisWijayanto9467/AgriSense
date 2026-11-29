import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/scan_api.dart';
import '../../data/scan_repository.dart';
import '../../domain/scan_result.dart';

import 'dart:convert';

class ScanProvider extends ChangeNotifier {
  final ScanApi _api;
  final ScanRepository _repository;

  ScanProvider({ScanApi? api, ScanRepository? repository})
    : _api = api ?? ScanApi(),
      _repository = repository ?? ScanRepository();

  ScanRepository get repository => _repository;

  // State
  bool _isAnalyzing = false;
  String? _errorMessage;
  ScanResult? _lastResult;
  List<ScanResult> _savedScans = [];
  StreamSubscription<List<ScanResult>>? _sub;

bool _notPlant = false;
String? _detectedObject;

bool get notPlant => _notPlant;
String? get detectedObject => _detectedObject;
  bool get isAnalyzing => _isAnalyzing;
  String? get errorMessage => _errorMessage;
  ScanResult? get lastResult => _lastResult;
  List<ScanResult> get savedScans => _savedScans;

  void startListening() {
    _sub?.cancel();
    _sub = _repository.streamScans().listen(
      (data) {
        _savedScans = data;
        notifyListeners();
      },
      onError: (e) {
        debugPrint('❌ streamScans: $e');
      },
    );
  }

  Future<ScanResult?> analyze({
  required String mode,
  required String base64Image,
}) async {
  _isAnalyzing = true;
  _errorMessage = null;
  _notPlant = false;
  _detectedObject = null;
  notifyListeners();

  try {
    final rawResponse = await _api.analyzePlant(
      mode: mode,
      base64Image: base64Image,
    );

    final parsed = _parseResponse(rawResponse);

    // Validasi: objek bukan tanaman/buah/pohon
    final isPlant = parsed['isPlant'];
    if (isPlant == false || isPlant.toString().toLowerCase() == 'false') {
      _notPlant = true;
      _detectedObject = parsed['detectedObject']?.toString();
      _isAnalyzing = false;
      notifyListeners();
      return null;
    }

    final result = ScanResult(
      id: '',
      mode: mode,
      imageBase64: base64Image,
      plantName: parsed['plantName'] ?? 'Unknown',
      scientificName: parsed['scientificName'] ?? '',
      description: parsed['description'] ?? '',
      primaryFinding: parsed['primaryFinding'] ?? 'No finding',
      findingDescription: parsed['findingDescription'] ?? '',
      severity: parsed['severity'] ?? 'Healthy',
      confidence: (parsed['confidence'] as num?)?.toInt() ?? 0,
      visualIndicators: List<String>.from(parsed['visualIndicators'] ?? []),
      recommendedSteps: List<String>.from(parsed['recommendedSteps'] ?? []),
      rawResponse: rawResponse,
      createdAt: DateTime.now(),
    );

    _lastResult = result;
    _isAnalyzing = false;
    notifyListeners();
    return result;
  } catch (e) {
    debugPrint('❌ analyze: $e');
    _errorMessage = _friendlyError(e.toString());
    _isAnalyzing = false;
    notifyListeners();
    return null;
  }
}

  Future<bool> saveResult(ScanResult result) async {
    try {
      await _repository.saveScan(result);
      return true;
    } catch (e) {
      debugPrint('❌ saveScan: $e');
      _errorMessage = 'Gagal menyimpan hasil scan: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteResult(String id) async {
    try {
      await _repository.deleteScan(id);
      return true;
    } catch (e) {
      debugPrint('❌ deleteScan: $e');
      return false;
    }
  }

  /// Parse JSON dari respons AI (kadang AI membungkus dengan ```json)
  Map<String, dynamic> _parseResponse(String raw) {
    String cleaned = raw.trim();

    // Hapus markdown code block jika ada
    if (cleaned.startsWith('```')) {
      cleaned = cleaned.replaceAll(RegExp(r'^```(json)?\s*'), '');
      cleaned = cleaned.replaceAll(RegExp(r'\s*```$'), '');
    }

    try {
      return Map<String, dynamic>.from(
        // ignore: avoid_dynamic_calls
        (const _JsonDecoder().convert(cleaned) as Map),
      );
    } catch (e) {
      debugPrint('⚠️ Failed to parse JSON, using fallback: $e');
      return {
        'plantName': 'Unknown',
        'scientificName': '',
        'primaryFinding': raw,
        'severity': 'Healthy',
        'confidence': 0,
        'visualIndicators': <String>[],
        'recommendedSteps': <String>[],
      };
    }
  }

  String _friendlyError(String error) {
    if (error.contains('401') || error.contains('403')) {
      return 'API Key OpenRouter bermasalah. Periksa kembali.';
    }
    if (error.contains('429')) {
      return 'Terlalu banyak permintaan. Tunggu 1-2 menit.';
    }
    if (error.contains('503')) {
      return 'Server AI sibuk. Coba lagi nanti.';
    }
    return 'Gagal menganalisis. Coba lagi.';
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

// Helper kecil untuk decode JSON
class _JsonDecoder {
  const _JsonDecoder();
  dynamic convert(String source) {
    try {
      return jsonDecode(source);
    } catch (_) {
      return {};
    }
  }
}
