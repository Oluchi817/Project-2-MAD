import 'package:flutter_test/flutter_test.dart';
import 'package:tropica_guide/models/app_user.dart';

void main() {
  group('Auth & Private Preferences Verification', () {
    test('serializes and restores private UserPreferences accurately', () {
      const prefs = UserPreferences(
        maxBudget: 2200.0,
        preferredSeason: 'spring',
        pace: 'relaxed',
        wheelchairAccessible: true,
      );

      final restored = UserPreferences.fromMap(prefs.toMap());
      expect(restored.maxBudget, 2200.0);
      expect(restored.preferredSeason, 'spring');
      expect(restored.pace, 'relaxed');
      expect(restored.wheelchairAccessible, isTrue);
    });

    test('serializes AppUser profile with XP and badges', () {
      const user = AppUser(
        uid: 'uid_marquez',
        displayName: 'Marquez Johnson',
        email: 'marquez@example.com',
        xp: 150,
        badges: ['early_planner'],
      );

      final restored = AppUser.fromMap(user.toMap(), user.uid);
      expect(restored.uid, 'uid_marquez');
      expect(restored.xp, 150);
      expect(restored.badges, contains('early_planner'));
    });
  });
}
