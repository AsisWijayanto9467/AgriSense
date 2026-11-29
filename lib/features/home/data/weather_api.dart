import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/constants/api_constants.dart';
import '../domain/weather_model.dart';

class WeatherApi {
  final http.Client _client;

  WeatherApi({http.Client? client}) : _client = client ?? http.Client();

  Future<WeatherModel> fetch({
    required double latitude,
    required double longitude,
  }) async {
    final uri = Uri.parse(ApiConstants.openMeteoBaseUrl).replace(
      queryParameters: {
        'latitude': latitude.toString(),
        'longitude': longitude.toString(),
        'current':
            'temperature_2m,relative_humidity_2m,apparent_temperature,is_day,weather_code,wind_speed_10m',
        'hourly': 'temperature_2m,precipitation_probability,weather_code',
        'daily': 'temperature_2m_max,temperature_2m_min',
        'timezone': 'auto',
        'forecast_days': '2',
      },
    );

    final response = await _client.get(uri).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception('Weather API error (${response.statusCode})');
    }

    return WeatherModel.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }
}