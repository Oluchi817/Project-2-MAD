import 'package:cloud_firestore/cloud_firestore.dart';

class TripInvite {
  final String id;
  final String tripId;
  final String email;
  final String role; // 'editor' | 'viewer'
  final String status; // 'pending' | 'accepted' | 'declined'
  final String invitedBy;
  final DateTime createdAt;

  const TripInvite({
    required this.id,
    required this.tripId,
    required this.email,
    this.role = 'editor',
    this.status = 'pending',
    required this.invitedBy,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'tripId': tripId,
        'email': email,
        'role': role,
        'status': status,
        'invitedBy': invitedBy,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory TripInvite.fromMap(Map<String, dynamic> map, String id) => TripInvite(
        id: id,
        tripId: map['tripId'] ?? '',
        email: map['email'] ?? '',
        role: map['role'] ?? 'editor',
        status: map['status'] ?? 'pending',
        invitedBy: map['invitedBy'] ?? '',
        createdAt: map['createdAt'] != null
            ? (map['createdAt'] as Timestamp).toDate()
            : DateTime.now(),
      );
}
