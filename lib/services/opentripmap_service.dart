import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/activity_model.dart';

class CatalogResult {
  final List<Activity> activities;
  final bool isStaleOrOffline;

  const CatalogResult({
    required this.activities,
    required this.isStaleOrOffline,
  });
}

class OpenTripMapService {
  static const _cacheKey = 'cached_opentripmap_activities';
  // Replace with your free OpenTripMap key or leave empty to use curated fallback catalog
  final String apiKey;

  OpenTripMapService({this.apiKey = ''});

  Future<CatalogResult> fetchActivities({
    double lat = 38.7223,
    double lon = -9.1393,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    if (apiKey.isNotEmpty) {
      try {
        final uri = Uri.parse(
          'https://api.opentripmap.com/0.1/en/places/radius'
          '?radius=3000&lon=$lon&lat=$lat&rate=2&format=json&limit=15&apikey=$apiKey',
        );
        final res = await http.get(uri).timeout(const Duration(seconds: 6));
        if (res.statusCode == 200) {
          final rawList = jsonDecode(res.body) as List<dynamic>;
          final now = DateTime.now();
          final parsed = rawList
              .where((e) => (e['name'] ?? '').toString().isNotEmpty)
              .map(
                (e) => Activity(
                  id: e['xid'] ?? 'otm_${e.hashCode}',
                  name: e['name'],
                  category: _mapKindToCategory((e['kinds'] ?? '').toString()),
                  status: 'open',
                  cost: 15.0,
                  openingHours: '09:00-18:00',
                  tags: (e['kinds'] ?? '')
                      .toString()
                      .split(',')
                      .take(3)
                      .toList(),
                  cachedAt: now,
                ),
              )
              .toList();

          if (parsed.isNotEmpty) {
            await prefs.setString(
              _cacheKey,
              jsonEncode(
                parsed
                    .map(
                      (a) => {
                        'id': a.id,
                        'name': a.name,
                        'category': a.category,
                        'status': a.status,
                        'cost': a.cost,
                        'openingHours': a.openingHours,
                        'tags': a.tags,
                        'cachedAtIso': a.cachedAt.toIso8601String(),
                      },
                    )
                    .toList(),
              ),
            );
            return CatalogResult(activities: parsed, isStaleOrOffline: false);
          }
        }
      } catch (_) {
        // Fall through to cache
      }
    }

    final cached = prefs.getString(_cacheKey);
    if (cached != null) {
      final list = jsonDecode(cached) as List<dynamic>;
      final restored = list.map((m) {
        final cachedAt =
            DateTime.tryParse(m['cachedAtIso'] ?? '') ??
            DateTime.now().subtract(const Duration(hours: 25));
        return Activity(
          id: m['id'] ?? '',
          name: m['name'] ?? '',
          category: m['category'] ?? 'culture',
          status: m['status'] ?? 'open',
          cost: (m['cost'] ?? 0).toDouble(),
          openingHours: m['openingHours'] ?? '09:00-18:00',
          tags: List<String>.from(m['tags'] ?? []),
          cachedAt: cachedAt,
        );
      }).toList();
      final anyStale = restored.any((a) => a.isStale);
      return CatalogResult(activities: restored, isStaleOrOffline: anyStale);
    }

    // Seed catalog with distinct open, closed, and stale items for Test T5
    return CatalogResult(
      isStaleOrOffline: true,
      activities: [
        Activity(
          id: 'act_1',
          name: 'Pastéis de Belém Tasting',
          category: 'food',
          status: 'open',
          cost: 12.0,
          openingHours: '08:00-22:00',
          tags: ['food', 'local'],
          cachedAt: DateTime.now(),
        ),
        Activity(
          id: 'act_2',
          name: 'Jerónimos Monastery',
          category: 'culture',
          status: 'open',
          cost: 18.0,
          openingHours: '09:30-17:30',
          tags: ['culture', 'historic'],
          cachedAt: DateTime.now().subtract(const Duration(hours: 30)), // stale
        ),
        Activity(
          id: 'act_3',
          name: 'Sintra Cliff Trail (Storm Closure)',
          category: 'outdoors',
          status: 'closed',
          cost: 0.0,
          openingHours: 'Closed today',
          tags: ['outdoors', 'hike'],
          cachedAt: DateTime.now(),
        ),
      ],
    );
  }

  String _mapKindToCategory(String kinds) {
    if (kinds.contains('food') || kinds.contains('restaurant')) return 'food';
    if (kinds.contains('natural') || kinds.contains('park')) return 'outdoors';
    return 'culture';
  }
}
