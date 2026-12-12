class UserPreferences {
  final double maxBudget;
  final String preferredSeason;
  final String pace; // 'relaxed', 'balanced', 'packed'
  final bool wheelchairAccessible;

  const UserPreferences({
    this.maxBudget = 1500.0,
    this.preferredSeason = 'summer',
    this.pace = 'balanced',
    this.wheelchairAccessible = false,
  });

  Map<String, dynamic> toMap() => {
        'maxBudget': maxBudget,
        'preferredSeason': preferredSeason,
        'pace': pace,
        'wheelchairAccessible': wheelchairAccessible,
      };

  factory UserPreferences.fromMap(Map<String, dynamic> map) => UserPreferences(
        maxBudget: (map['maxBudget'] ?? 1500.0).toDouble(),
        preferredSeason: map['preferredSeason'] ?? 'summer',
        pace: map['pace'] ?? 'balanced',
        wheelchairAccessible: map['wheelchairAccessible'] ?? false,
      );
}

class AppUser {
  final String uid;
  final String displayName;
  final String email;
  final String? photoUrl;
  final int xp;
  final List<String> badges;

  const AppUser({
    required this.uid,
    required this.displayName,
    required this.email,
    this.photoUrl,
    this.xp = 0,
    this.badges = const [],
  });

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'displayName': displayName,
        'email': email,
        'photoUrl': photoUrl,
        'xp': xp,
        'badges': badges,
      };

  factory AppUser.fromMap(Map<String, dynamic> map, String id) => AppUser(
        uid: id,
        displayName: map['displayName'] ?? '',
        email: map['email'] ?? '',
        photoUrl: map['photoUrl'],
        xp: (map['xp'] ?? 0) as int,
        badges: List<String>.from(map['badges'] ?? []),
      );
}