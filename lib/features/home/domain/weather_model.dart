class HourlyWeather {
  final DateTime time;
  final double temperature;
  final int rainChance;
  final int weatherCode;

  const HourlyWeather({
    required this.time,
    required this.temperature,
    required this.rainChance,
    required this.weatherCode,
  });
}

class WeatherModel {
  final double temperature;
  final double apparentTemperature;
  final int humidity;
  final double windSpeed; // km/h
  final int weatherCode;
  final bool isDay;
  final int rainChance; // peluang hujan jam ini (%)
  final double tempMax;
  final double tempMin;
  final List<HourlyWeather> hourly; // jam ini + beberapa jam ke depan

  const WeatherModel({
    required this.temperature,
    required this.apparentTemperature,
    required this.humidity,
    required this.windSpeed,
    required this.weatherCode,
    required this.isDay,
    required this.rainChance,
    required this.tempMax,
    required this.tempMin,
    required this.hourly,
  });

  factory WeatherModel.fromJson(Map<String, dynamic> json) {
    final current = json['current'] as Map<String, dynamic>;
    final hourlyJson = json['hourly'] as Map<String, dynamic>;
    final daily = json['daily'] as Map<String, dynamic>;

    final currentTime = DateTime.parse(current['time'] as String);
    final startOfHour = DateTime(
      currentTime.year,
      currentTime.month,
      currentTime.day,
      currentTime.hour,
    );

    final times = (hourlyJson['time'] as List).cast<String>();
    final temps = hourlyJson['temperature_2m'] as List;
    final rains = hourlyJson['precipitation_probability'] as List;
    final codes = hourlyJson['weather_code'] as List;

    final hours = <HourlyWeather>[];
    for (var i = 0; i < times.length && hours.length < 6; i++) {
      final t = DateTime.parse(times[i]);
      if (t.isBefore(startOfHour)) continue;
      hours.add(HourlyWeather(
        time: t,
        temperature: (temps[i] as num?)?.toDouble() ?? 0,
        rainChance: (rains[i] as num?)?.toInt() ?? 0,
        weatherCode: (codes[i] as num?)?.toInt() ?? 0,
      ));
    }

    return WeatherModel(
      temperature: (current['temperature_2m'] as num).toDouble(),
      apparentTemperature:
          (current['apparent_temperature'] as num?)?.toDouble() ??
              (current['temperature_2m'] as num).toDouble(),
      humidity: (current['relative_humidity_2m'] as num?)?.toInt() ?? 0,
      windSpeed: (current['wind_speed_10m'] as num?)?.toDouble() ?? 0,
      weatherCode: (current['weather_code'] as num?)?.toInt() ?? 0,
      isDay: ((current['is_day'] as num?)?.toInt() ?? 1) == 1,
      rainChance: hours.isNotEmpty ? hours.first.rainChance : 0,
      tempMax: ((daily['temperature_2m_max'] as List).first as num).toDouble(),
      tempMin: ((daily['temperature_2m_min'] as List).first as num).toDouble(),
      hourly: hours,
    );
  }

  /// Saran perawatan tanaman berdasarkan kondisi cuaca.
  String get careTip {
    final maxRain = hourly.fold<int>(
      rainChance,
      (max, h) => h.rainChance > max ? h.rainChance : max,
    );
    if (maxRain >= 60) {
      return 'Rain is likely soon. Skip watering outdoor plants and check drainage.';
    }
    if (temperature >= 33) {
      return 'It is hot today. Water in the early morning or late afternoon.';
    }
    if (humidity >= 85) {
      return 'High humidity can trigger fungal disease. Check leaves for spots.';
    }
    return 'Good conditions for plant care today.';
  }
}