import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/tropica_models.dart';

class OpenTripMapDiscoverService {
  final String apiKey;
  final http.Client _client;

  OpenTripMapDiscoverService({
    required this.apiKey,
    http.Client? client,
  }) : _client = client ?? http.Client();

  static const String _baseUrl =
      'https://api.opentripmap.com/0.1/en/places';

  Future<DiscoverSearchResult> search({
    required String location,
    required String category,
    required int radiusMeters,
  }) async {
    if (apiKey.isEmpty) {
      throw Exception('OpenTripMap API key is missing.');
    }

    try {
      // Find the coordinates for the requested location.
      final locationUri = Uri.parse('$_baseUrl/geoname').replace(
        queryParameters: {
          'name': location,
          'apikey': apiKey,
        },
      );

      final locationResponse = await _client.get(locationUri);

      if (locationResponse.statusCode != 200) {
        throw Exception('Could not find the requested location.');
      }

      final locationData =
          jsonDecode(locationResponse.body) as Map<String, dynamic>;

      final latitude = (locationData['lat'] as num?)?.toDouble();
      final longitude = (locationData['lon'] as num?)?.toDouble();

      if (latitude == null || longitude == null) {
        throw Exception('Location coordinates were not found.');
      }

      // Search for attractions around the coordinates.
      final queryParameters = <String, String>{
        'radius': radiusMeters.toString(),
        'lon': longitude.toString(),
        'lat': latitude.toString(),
        'format': 'json',
        'limit': '50',
        'apikey': apiKey,
      };

      final kinds = _categoryToKinds(category);
      if (kinds.isNotEmpty) {
        queryParameters['kinds'] = kinds;
      }

      final searchUri = Uri.parse('$_baseUrl/radius').replace(
        queryParameters: queryParameters,
      );

      final searchResponse = await _client.get(searchUri);

      if (searchResponse.statusCode != 200) {
        throw Exception('Activity search failed.');
      }

      final decoded = jsonDecode(searchResponse.body);

      if (decoded is! List) {
        throw Exception('Unexpected response from OpenTripMap.');
      }

      final activities = decoded
          .whereType<Map<String, dynamic>>()
          .map(
            (item) => Activity.fromJson(
              item,
              distanceMeters:
                  (item['dist'] as num?)?.toDouble(),
            ),
          )
          .where((activity) => activity.name.isNotEmpty)
          .toList();

      return DiscoverSearchResult(
        activities: activities,
        isStale: false,
      );
    } catch (error) {
      throw Exception('Unable to discover activities: $error');
    }
  }

  String _categoryToKinds(String category) {
    switch (category.toLowerCase()) {
      case 'culture':
      case 'history':
      case 'museums':
        return 'museums,historic';
      case 'nature':
      case 'outdoors':
        return 'natural,parks';
      case 'food':
        return 'foods';
      case 'entertainment':
        return 'amusements,interesting_places';
      case 'architecture':
        return 'architecture';
      case 'all':
      default:
        return '';
    }
  }

  void dispose() {
    _client.close();
  }
}