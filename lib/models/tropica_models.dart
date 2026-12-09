
class Activity {
  final String id;
  final String name;
  final String description;
  final List<String> kinds;
  final double? cost;
  final bool? isAvailable;
  final double? distanceMeters;
  final bool isStale;
  final double? latitude;
  final double? longitude;

  const Activity({
    required this.id,
    required this.name,
    this.description = '',
    this.kinds = const [],
    this.cost,
    this.isAvailable,
    this.distanceMeters,
    this.isStale = false,
    this.latitude,
    this.longitude,
  });

  factory Activity.fromJson(
    Map<String, dynamic> json, {
    double? distanceMeters,
    bool isStale = false,
  }) {
    return Activity(
      id: json['xid']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unnamed activity',
      description: json['wikipedia_extracts']?['text']?.toString() ?? '',
      kinds: (json['kinds']?.toString() ?? '')
          .split(',')
          .where((kind) => kind.isNotEmpty)
          .toList(),
      distanceMeters: distanceMeters,
      isStale: isStale,
      latitude: (json['point']?['lat'] as num?)?.toDouble(),
      longitude: (json['point']?['lon'] as num?)?.toDouble(),
    );
  }
}

class DiscoverSearchResult {
  final List<Activity> activities;
  final bool isStale;

  const DiscoverSearchResult({
    required this.activities,
    this.isStale = false,
  });
}

class PlanActivity {
  final String name;
  final int day;
  final int startMinutes;
  final int durationMinutes;
  final double cost;

  const PlanActivity({
    required this.name,
    required this.day,
    required this.startMinutes,
    required this.durationMinutes,
    this.cost = 0,
  });

  int get endMinutes => startMinutes + durationMinutes;
}

class TripPlan {
  final String name;
  final double totalCost;
  final double preferenceCoverage;
  final bool feasible;
  final String explanation;
  final List<PlanActivity> activities;
  final bool isFallback;

  const TripPlan({
    required this.name,
    required this.totalCost,
    required this.preferenceCoverage,
    required this.feasible,
    required this.explanation,
    required this.activities,
    this.isFallback = false,
  });
}
