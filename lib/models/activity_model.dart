import 'package:cloud_firestore/cloud_firestore.dart';

class Activity {
  final String id;
  final String name;
  final String category; // 'food', 'culture', 'outdoors', 'transit'
  final String status; // 'open', 'closed'
  final double cost;
  final String openingHours;
  final List<String> tags;
  final DateTime cachedAt;

  const Activity({
    required this.id,
    required this.name,
    required this.category,
    this.status = 'open',
    required this.cost,
    this.openingHours = '09:00-18:00',
    this.tags = const [],
    required this.cachedAt,
  });

  bool get isStale => DateTime.now().difference(cachedAt).inHours >= 24;

  Map<String, dynamic> toMap() => {
        'name': name,
        'category': category,
        'status': status,
        'cost': cost,
        'openingHours': openingHours,
        'tags': tags,
        'cachedAt': Timestamp.fromDate(cachedAt),
      };

  factory Activity.fromMap(Map<String, dynamic> map, String id) => Activity(
        id: id,
        name: map['name'] ?? '',
        category: map['category'] ?? 'culture',
        status: map['status'] ?? 'open',
        cost: (map['cost'] ?? 0).toDouble(),
        openingHours: map['openingHours'] ?? '09:00-18:00',
        tags: List<String>.from(map['tags'] ?? []),
        cachedAt: map['cachedAt'] != null
            ? (map['cachedAt'] as Timestamp).toDate()
            : DateTime.now(),
      );
}
