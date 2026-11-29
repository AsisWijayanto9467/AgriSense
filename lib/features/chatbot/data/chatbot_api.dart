import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../../core/constants/api_constants.dart';

class ChatbotApi {
  final http.Client _client;

  ChatbotApi({http.Client? client}) : _client = client ?? http.Client();

  static const List<String> _offTopicKeywords = [
    'politik', 'presiden', 'pemilu', 'partai',
    'resep', 'masak', 'makanan', 'kuliner',
    'film', 'musik', 'lagu', 'artis',
    'bola', 'sepakbola', 'olahraga',
    'coding', 'program', 'flutter', 'dart',
    'matematika', 'fisika', 'kimia',
    'saham', 'crypto', 'bitcoin', 'investasi',
    'pacaran', 'cinta', 'jodoh',
    'game', 'gaming', 'pubg', 'mobile legends',
  ];

  static const List<String> _onTopicKeywords = [
    'tanaman', 'tanam', 'daun', 'akar', 'batang',
    'siram', 'air', 'pupuk', 'pemupukan',
    'hama', 'penyakit', 'jamur', 'ulat',
    'cabai', 'tomat', 'bayam', 'mangga', 'padi', 'jagung',
    'bunga', 'buah', 'sayur', 'kebun', 'pot',
    'grow', 'plant', 'leaf', 'water', 'fertil',
    'soil', 'root', 'garden', 'gardening',
    'pruning', 'harvest', 'panen', 'bibit',
  ];

  Future<String> sendMessage({required String text, String? base64Image}) async {
    // ⭐ Cek topik
    if (!_checkTopic(text)) {
      return 'Maaf, saya hanya bisa membantu seputar **tanaman, perawatan, '
             'dan pertanian**. Ada yang bisa saya bantu tentang tanaman Anda? 🌱';
    }

    final url = Uri.parse(ApiConstants.groqBaseUrl);

    final List<Map<String, dynamic>> contentParts = [];
    if (text.isNotEmpty) {
      contentParts.add({'type': 'text', 'text': text});
    }
    if (base64Image != null && base64Image.isNotEmpty) {
      contentParts.add({
        'type': 'image_url',
        'image_url': {'url': 'data:image/jpeg;base64,$base64Image'}
      });
    }

    final body = jsonEncode({
      'model': ApiConstants.groqModel,
      'messages': [
        {
          'role': 'system',
          'content': 'You are AgriSense AI, a helpful and expert plant care assistant.\n\n'
              'STRICT RULES:\n'
              '1. ONLY answer questions about plants, gardening, farming, agriculture.\n'
              '2. If user asks off-topic (politics, coding, recipes), politely decline and redirect.\n'
              '3. FORMAT: Use Markdown for clarity:\n'
              '   - Use **bold** for key terms\n'
              '   - Use *italic* for emphasis\n'
              '   - Use `- ` for bullet lists\n'
              '   - Use `1. ` for numbered lists\n'
              '   - Use `## ` for section headings when listing multiple tips\n'
              '   - Use tables only when comparing 3+ items\n'
              '   - Use ``` for code blocks (rarely needed)\n'
              '4. Keep answers concise, friendly, and actionable.\n'
              '5. Always respond in the same language the user uses (Indonesian or English).\n'
              '6. Do NOT use emojis excessively (max 1-2 per response).'
        },
        {
          'role': 'user',
          'content': contentParts.length == 1
              ? contentParts.first['text']
              : contentParts,
        }
      ],
      'temperature': 0.7,
      'max_tokens': 1024,
    });

    try {
      final response = await _client.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${ApiConstants.groqApiKey}',
        },
        body: body,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final choices = data['choices'] as List?;
        if (choices != null && choices.isNotEmpty) {
          final message = choices[0]['message'];
          final content = message['content'] as String?;
          if (content != null && content.isNotEmpty) {
            return content; // ⭐ Kembalikan markdown mentah
          }
        }
        return 'Maaf, saya tidak bisa memproses itu.';
      } else {
        final errorBody = jsonDecode(response.body);
        final errorMsg = errorBody['error']?['message'] ?? response.body;
        throw Exception('API Error (${response.statusCode}): $errorMsg');
      }
    } catch (e) {
      if (kDebugMode) debugPrint('🔴 [Groq Exception] $e');
      rethrow;
    }
  }

  bool _checkTopic(String text) {
    if (text.isEmpty) return true;
    final lower = text.toLowerCase();
    for (final kw in _onTopicKeywords) {
      if (lower.contains(kw)) return true;
    }
    for (final kw in _offTopicKeywords) {
      if (lower.contains(kw)) return false;
    }
    return true;
  }
}