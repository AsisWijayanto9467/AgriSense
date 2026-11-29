import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import '../domain/location_model.dart';

class LocationService {
  final http.Client _client;

  LocationService({http.Client? client}) : _client = client ?? http.Client();

  /// Cek layanan & izin lokasi, lalu ambil posisi pengguna.
  /// [requestPermission] = true akan memunculkan dialog izin sistem bila perlu.
  Future<LocationResult> getLocation({bool requestPermission = true}) async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return const LocationResult(LocationStatus.serviceDisabled);

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && requestPermission) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationResult(LocationStatus.deniedForever);
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.unableToDetermine) {
        return const LocationResult(LocationStatus.denied);
      }

      Position? position;
      try {
        // Akurasi rendah sudah cukup untuk cuaca dan jauh lebih cepat
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: Duration(seconds: 15),
          ),
        );
      } catch (_) {
        try {
          position = await Geolocator.getLastKnownPosition();
        } catch (_) {}
      }
      if (position == null) return const LocationResult(LocationStatus.error);

      final label = await _labelFor(position.latitude, position.longitude);
      return LocationResult(
        LocationStatus.ready,
        UserLocation(
          latitude: position.latitude,
          longitude: position.longitude,
          label: label,
        ),
      );
    } catch (_) {
      return const LocationResult(LocationStatus.error);
    }
  }

  Future<void> openLocationSettings() async {
    await Geolocator.openLocationSettings();
  }

  Future<void> openAppSettings() async {
    await Geolocator.openAppSettings();
  }

  /// Nama tempat dari koordinat (BigDataCloud, gratis tanpa API key).
  /// Jika gagal, mengembalikan koordinat agar cuaca tetap tampil.
  Future<String> _labelFor(double lat, double lng) async {
    final fallback = '${lat.toStringAsFixed(2)}, ${lng.toStringAsFixed(2)}';

    try {
      final uri = Uri.https(
        'api.bigdatacloud.net',
        '/data/reverse-geocode-client',
        {
          'latitude': lat.toString(),
          'longitude': lng.toString(),
          'localityLanguage': 'id',
        },
      );

      final response =
          await _client.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return fallback;

      final data = jsonDecode(response.body);
      if (data is! Map<String, dynamic>) return fallback;

      // Ambil maksimal dua bagian nama, misalnya "Depok, Sleman"
      final parts = <String>[];
      for (final key in ['locality', 'city', 'principalSubdivision']) {
        final value = data[key];
        if (value is String) {
          final text = value.trim();
          if (text.isNotEmpty && !parts.contains(text)) parts.add(text);
        }
        if (parts.length == 2) break;
      }

      return parts.isNotEmpty ? parts.join(', ') : fallback;
    } catch (_) {
      return fallback;
    }
  }
}