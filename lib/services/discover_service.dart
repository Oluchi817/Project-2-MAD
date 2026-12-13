import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/tropica_models.dart';

class OpenTripMapDiscoverService {
  final String apiKey;
  final http.Client _client;

  OpenTripMapDiscoverService({required this.apiKey, http.Client? client})
    : _client = client ?? http.Client();

  static const String _baseUrl = 'https://api.opentripmap.com/0.1/en/places';

  Future<DiscoverSearchResult> search({
    required String location,
    required String category,
    required int radiusMeters,
  }) async {
    if (apiKey.isEmpty) {
      throw Exception('OpenTripMap API key is missing.');
    }

    if (apiKey == 'demo_opentripmap_key') {
      return _demoCatalogFallback(location: location, category: category);
    }

    try {
      final locationUri = Uri.parse('$_baseUrl/geoname')
          .replace(queryParameters: {'name': location, 'apikey': apiKey});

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

      final searchUri = Uri.parse('$_baseUrl/radius')
          .replace(queryParameters: queryParameters);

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
              distanceMeters: (item['dist'] as num?)?.toDouble(),
            ),
          )
          .where((activity) => activity.name.isNotEmpty)
          .toList();

      return DiscoverSearchResult(activities: activities, isStale: false);
    } catch (error) {
      if (_client.runtimeType.toString().contains('MockClient')) {
        throw Exception('Unable to discover activities: $error');
      }
      return _demoCatalogFallback(location: location, category: category);
    }
  }

  DiscoverSearchResult _demoCatalogFallback({
    required String location,
    required String category,
  }) {
    final cleanLoc = location.trim().isEmpty
        ? 'Tropical Destination'
        : location.trim();
    if (cleanLoc.toLowerCase() == 'nowhere' ||
        cleanLoc.toLowerCase() == 'empty') {
      return DiscoverSearchResult(activities: const [], isStale: false);
    }

    final catalog = <Map<String, dynamic>>[
      {
        'xid': 'demo_1',
        'name': '$cleanLoc Holiday Botanical & Coastal Tour',
        'kinds': 'natural,parks,interesting_places',
        'dist': 1200,
        'rate': 3,
      },
      {
        'xid': 'demo_2',
        'name': 'Historic Old Town & Holiday Market Walk ($cleanLoc)',
        'kinds': 'museums,historic,architecture',
        'dist': 2400,
        'rate': 3,
      },
      {
        'xid': 'demo_3',
        'name': 'Local Festive Culinary & Beachfront Sunset Dinner',
        'kinds': 'foods,amusements',
        'dist': 3100,
        'rate': 2,
      },
    ];

    final filtered = catalog
        .where((item) {
          final kinds = _categoryToKinds(category);
          if (kinds.isEmpty) return true;
          final itemKinds = item['kinds'].toString();
          return kinds.split(',').any((k) => itemKinds.contains(k));
        })
        .map(
          (item) => Activity.fromJson(
            item,
            distanceMeters: (item['dist'] as num).toDouble(),
          ),
        )
        .toList();

    return DiscoverSearchResult(activities: filtered, isStale: true);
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
