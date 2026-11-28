import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/constants/api_constants.dart';
import '../domain/plant_species.dart';

class PlantSpeciesRepository {
  final http.Client _client;

  PlantSpeciesRepository({http.Client? client}) : _client = client ?? http.Client();

  // Fetch List
  Future<List<PlantSpecies>> fetchSpeciesList({String query = '', int page = 1}) async {
    final url = Uri.parse(
        '${ApiConstants.perenualBaseUrl}/species-list?key=${ApiConstants.perenualApiKey}&page=$page&q=$query');

    final response = await _client.get(url);
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final List results = data['data'] ?? [];
      return results.map((e) => PlantSpecies.fromMap(e)).toList();
    } else {
      throw Exception('Gagal memuat daftar tanaman (Error: ${response.statusCode})');
    }
  }

  // Fetch Detail
  Future<PlantSpecies> fetchSpeciesDetail(int id) async {
    final url = Uri.parse(
        '${ApiConstants.perenualBaseUrl}/species/details/$id?key=${ApiConstants.perenualApiKey}');

    final response = await _client.get(url);
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return PlantSpecies.fromMap(data);
    } else {
      throw Exception('Gagal memuat detail tanaman (Error: ${response.statusCode})');
    }
  }
}