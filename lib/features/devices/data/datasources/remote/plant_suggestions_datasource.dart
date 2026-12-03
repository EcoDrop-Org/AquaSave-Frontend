import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../../core/constants/app_constants.dart';

/// Candidato de planta con su foto, para "¿No está en la lista?".
class PlantSuggestion {
  final String commonName;
  final String scientificName;
  final String imageUrl;

  const PlantSuggestion({
    required this.commonName,
    required this.scientificName,
    required this.imageUrl,
  });

  factory PlantSuggestion.fromJson(Map<String, dynamic> json) =>
      PlantSuggestion(
        commonName: json['commonName'] as String,
        scientificName: json['scientificName'] as String,
        imageUrl: json['imageUrl'] as String,
      );
}

/// GET /api/irrigation/plant-suggestions?q=…
///
/// Todos los candidatos traen foto: el backend descarta los que no la
/// tienen, porque la pantalla exige elegir una imagen.
class PlantSuggestionsDataSource {
  final http.Client client;

  const PlantSuggestionsDataSource({required this.client});

  Future<List<PlantSuggestion>> search(String term) async {
    final query = term.trim();
    if (query.length < 2) return const [];

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(AppConstants.authTokenKey);
    if (token == null || token.isEmpty) return const [];

    final uri = Uri.parse(
      '${AppConstants.apiBaseUrl}/api/irrigation/plant-suggestions',
    ).replace(queryParameters: {'q': query});

    final response = await client
        .get(
          uri,
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
          },
        )
        // Depende de una API externa; sin tope la busqueda se quedaria
        // colgada mientras el usuario escribe.
        .timeout(const Duration(seconds: 12));

    if (response.statusCode != 200) return const [];

    final body = json.decode(response.body) as Map<String, dynamic>;
    final list = body['suggestions'] as List<dynamic>? ?? const [];
    return list
        .cast<Map<String, dynamic>>()
        .map(PlantSuggestion.fromJson)
        .toList(growable: false);
  }
}
