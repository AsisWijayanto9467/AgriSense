import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/constants/api_constants.dart';

class ScanApi {
  final http.Client _client;

  ScanApi({http.Client? client}) : _client = client ?? http.Client();

  Future<String> analyzePlant({
    required String mode,
    required String base64Image,
  }) async {
    const plantCheck = '''
STEP 1 - VALIDATION: First decide whether the photo mainly shows a plant, tree, fruit, vegetable, flower, leaf, seed, or other living plant material.
If it does NOT (for example a person, animal, shoe, phone, furniture, building, vehicle, cooked dish, or any other non-plant object), return ONLY this JSON and nothing else:
{"isPlant": false, "detectedObject": "what you see, in Indonesian, max 4 words"}
''';

    final prompt = mode == 'disease'
        ? '''
You are a plant pathology expert.
$plantCheck
STEP 2 - ANALYSIS: If it is a plant, identify it and assess its health condition.

Return ONLY valid JSON (no markdown, no extra text).
All text values must be written in Indonesian, except "severity" which must be exactly one of: Healthy, Moderate, Critical.
{
  "isPlant": true,
  "plantName": "common name in Indonesian",
  "scientificName": "scientific name (Latin)",
  "description": "2-3 sentences describing this plant: characteristics, origin or habitat, and common uses",
  "primaryFinding": "short name of the disease or condition, or 'Tanaman sehat' if healthy",
  "findingDescription": "2-3 sentences explaining the condition: cause, symptoms, and how it spreads. If healthy, explain which signs show the plant is healthy",
  "severity": "Healthy|Moderate|Critical",
  "confidence": 85,
  "visualIndicators": ["visible sign 1", "visible sign 2"],
  "recommendedSteps": ["step 1", "step 2"]
}
'''
        : '''
You are a plant identification expert.
$plantCheck
STEP 2 - IDENTIFICATION: If it is a plant, identify the species.

Return ONLY valid JSON (no markdown, no extra text).
All text values must be written in Indonesian.
{
  "isPlant": true,
  "plantName": "common name in Indonesian",
  "scientificName": "scientific name (Latin)",
  "description": "3-4 sentences describing this plant: appearance, origin or habitat, growing conditions, and common uses",
  "primaryFinding": "one short sentence summarizing what the plant is",
  "severity": "Healthy",
  "confidence": 85,
  "visualIndicators": ["identifying characteristic 1", "identifying characteristic 2"],
  "recommendedSteps": ["care tip 1", "care tip 2"]
}
''';

    final body = jsonEncode({
      'model': ApiConstants.openRouterModel,
      'messages': [
        {
          'role': 'user',
          'content': [
            {'type': 'text', 'text': prompt},
            {
              'type': 'image_url',
              'image_url': {'url': 'data:image/jpeg;base64,$base64Image'},
            },
          ],
        },
      ],
      'temperature': 0.2,
      'max_tokens': 4096, // ⭐ NAIKKAN: reasoning model butuh token lebih banyak
    });

    try {
      final response = await _client.post(
        Uri.parse(ApiConstants.openRouterBaseUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${ApiConstants.openRouterApiKey}',
          'HTTP-Referer': ApiConstants.openRouterReferer,
          'X-Title': ApiConstants.openRouterTitle,
        },
        body: body,
      );

      if (kDebugMode) {
        debugPrint('🔵 [OpenRouter] Status: ${response.statusCode}');
      }

      if (response.statusCode != 200) {
        final errorBody = jsonDecode(response.body);
        final errorMsg = errorBody['error']?['message'] ?? response.body;
        throw Exception('API Error (${response.statusCode}): $errorMsg');
      }

      final data = jsonDecode(response.body);
      final choices = data['choices'] as List?;
      if (choices == null || choices.isEmpty) {
        throw Exception('Empty choices from AI');
      }

      final message = choices[0]['message'] as Map<String, dynamic>? ?? {};
      final finishReason = choices[0]['finish_reason'];

      // ⭐ PRIORITAS 1: Coba baca field `content` (jawaban final)
      String? content = message['content'] as String?;
      content = content?.trim();

      // ⭐ PRIORITAS 2: Jika content kosong, coba baca field `reasoning`
      if (content == null || content.isEmpty) {
        final reasoning = message['reasoning'] as String?;
        if (reasoning != null && reasoning.isNotEmpty) {
          debugPrint(
            '⚠️ Content kosong, menggunakan reasoning sebagai fallback',
          );
          content = reasoning;
        }
      }

      if (content == null || content.isEmpty) {
        throw Exception(
          'Empty response from AI (finish_reason: $finishReason). '
          'Coba lagi atau ganti model di ApiConstants.',
        );
      }

      return content;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('🔴 [OpenRouter Exception] $e');
      }
      rethrow;
    }
  }
}
