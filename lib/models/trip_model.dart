import 'package:cloud_firestore/cloud_firestore.dart';

class Trip {
  final String id;
  final String title;
  final String destination;
  final DateTime startDate;
  final DateTime endDate;
  final double budget;
  final String currency;
  final String ownerId;
  final List<String> members;
  final Map<String, String> roles; // uid -> 'owner' | 'editor' | 'viewer'
  final String? coverPhotoUrl;

  const Trip({
    required this.id,
    required this.title,
    required this.destination,
    required this.startDate,
    required this.endDate,
    required this.budget,
    this.currency = 'USD',
    required this.ownerId,
    required this.members,
    required this.roles,
    this.coverPhotoUrl,
  });

  Map<String, dynamic> toMap() => {
        'title': title,
        'destination': destination,
        'startDate': Timestamp.fromDate(startDate),
        'endDate': Timestamp.fromDate(endDate),
        'budget': budget,
        'currency': currency,
        'ownerId': ownerId,
        'members': members,
        'roles': roles,
        'coverPhotoUrl': coverPhotoUrl,
      };

  factory Trip.fromMap(Map<String, dynamic> map, String id) => Trip(
        id: id,
        title: map['title'] ?? '',
        destination: map['destination'] ?? '',
        startDate: (map['startDate'] as Timestamp).toDate(),
        endDate: (map['endDate'] as Timestamp).toDate(),
        budget: (map['budget'] ?? 0).toDouble(),
        currency: map['currency'] ?? 'USD',
        ownerId: map['ownerId'] ?? '',
        members: List<String>.from(map['members'] ?? []),
        roles: Map<String, String>.from(map['roles'] ?? {}),
        coverPhotoUrl: map['coverPhotoUrl'],
      );
}