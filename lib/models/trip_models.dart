import 'package:cloud_firestore/cloud_firestore.dart';

class UserPreferences {
  final double budget;
  final String season;
  final String pace;
  final String accessibility;

  const UserPreferences({
    this.budget = 1500.0,
    this.season = 'Summer',
    this.pace = 'Balanced',
    this.accessibility = 'Standard',
  });

  Map<String, dynamic> toMap() => {
        'budget': budget,
        'season': season,
        'pace': pace,
        'accessibility': accessibility,
      };

  factory UserPreferences.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const UserPreferences();
    return UserPreferences(
      budget: (map['budget'] as num?)?.toDouble() ?? 1500.0,
      season: map['season'] as String? ?? 'Summer',
      pace: map['pace'] as String? ?? 'Balanced',
      accessibility: map['accessibility'] as String? ?? 'Standard',
    );
  }
}

class AppUser {
  final String uid;
  final String name;
  final String email;
  final String? photoUrl;
  final int xp;
  final List<String> badges;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    this.photoUrl,
    this.xp = 0,
    this.badges = const ['First Explorer'],
  });

  Map<String, dynamic> toMap() => {
        'name': name,
        'email': email,
        'photoUrl': photoUrl,
        'xp': xp,
        'badges': badges,
      };

  factory AppUser.fromDoc(DocumentSnapshot> doc) {
    final data = doc.data() ?? {};
    return AppUser(
      uid: doc.id,
      name: data['name'] as String? ?? 'Traveler',
      email: data['email'] as String? ?? '',
      photoUrl: data['photoUrl'] as String?,
      xp: (data['xp'] as num?)?.toInt() ?? 0,
      badges: List<String>.from(data['badges'] ?? ['First Explorer']),
    );
  }
}

class Trip {
  final String id;
  final String title;
  final String destination;
  final DateTime startDate;
  final DateTime endDate;
  final double budget;
  final String ownerId;
  final List<String> members;
  final Map<String, String> roles; // uid -> 'owner' | 'editor' | 'viewer'

  const Trip({
    required this.id,
    required this.title,
    required this.destination,
    required this.startDate,
    required this.endDate,
    required this.budget,
    required this.ownerId,
    required this.members,
    required this.roles,
  });

  Map<String, dynamic> toMap() => {
        'title': title,
        'destination': destination,
        'startDate': Timestamp.fromDate(startDate),
        'endDate': Timestamp.fromDate(endDate),
        'budget': budget,
        'ownerId': ownerId,
        'members': members,
        'roles': roles,
      };

  factory Trip.fromDoc(DocumentSnapshot> doc) {
    final data = doc.data() ?? {};
    return Trip(
      id: doc.id,
      title: data['title'] as String? ?? 'Untitled Trip',
      destination: data['destination'] as String? ?? 'Tropical Destination',
      startDate: (data['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endDate: (data['endDate'] as Timestamp?)?.toDate() ??
          DateTime.now().add(const Duration(days: 3)),
      budget: (data['budget'] as num?)?.toDouble() ?? 1000.0,
      ownerId: data['ownerId'] as String? ?? '',
      members: List<String>.from(data['members'] ?? []),
      roles: Map<String, String>.from(data['roles'] ?? {}),
    );
  }
}

class ItineraryItem {
  final String id;
  final String title;
  final String category;
  final int startMinutes; // minutes from midnight (e.g., 540 = 9:00 AM)
  final int durationMinutes;
  final double cost;
  final int order;
  final int version;
  final bool isClosed;

  const ItineraryItem({
    required this.id,
    required this.title,
    this.category = 'Sightseeing',
    required this.startMinutes,
    required this.durationMinutes,
    required this.cost,
    required this.order,
    this.version = 1,
    this.isClosed = false,
  });

  int get endMinutes => startMinutes + durationMinutes;

  Map<String, dynamic> toMap() => {
        'title': title,
        'category': category,
        'startMinutes': startMinutes,
        'durationMinutes': durationMinutes,
        'cost': cost,
        'order': order,
        'version': version,
        'isClosed': isClosed,
      };

  factory ItineraryItem.fromDoc(DocumentSnapshot> doc) {
    final data = doc.data() ?? {};
    return ItineraryItem(
      id: doc.id,
      title: data['title'] as String? ?? 'Activity',
      category: data['category'] as String? ?? 'Sightseeing',
      startMinutes: (data['startMinutes'] as num?)?.toInt() ?? 540,
      durationMinutes: (data['durationMinutes'] as num?)?.toInt() ?? 60,
      cost: (data['cost'] as num?)?.toDouble() ?? 0.0,
      order: (data['order'] as num?)?.toInt() ?? 0,
      version: (data['version'] as num?)?.toInt() ?? 1,
      isClosed: data['isClosed'] as bool? ?? false,
    );
  }
}