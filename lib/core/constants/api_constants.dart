class ApiConstants {
  // Perenual API
  static const String perenualBaseUrl = 'https://perenual.com/api/v2';
  static const String perenualApiKey = 'sk-4ul76b098b9b2ec0e20875';

  // Groq API (untuk chatbot)
  static const String groqApiKey =
      String.fromEnvironment('GROQ_API_KEY');
  static const String groqBaseUrl = 'https://api.groq.com/openai/v1/chat/completions';
  static const String groqModel = 'openai/gpt-oss-120b';

  // ⭐ OpenRouter API (untuk Scan)
  static const String openRouterApiKey =
      String.fromEnvironment('OPENROUTER_API_KEY');
  static const String openRouterBaseUrl = 'https://openrouter.ai/api/v1/chat/completions';
  static const String openRouterModel = 'nvidia/nemotron-3-nano-omni-30b-a3b-reasoning:free';
  
  // Header tambahan yang direkomendasikan OpenRouter
  static const String openRouterReferer = 'https://agrisense.app';
  static const String openRouterTitle = 'AgriSense';

  // Open-Meteo (tanpa API key)
  static const String openMeteoBaseUrl = 'https://api.open-meteo.com/v1/forecast';
}
