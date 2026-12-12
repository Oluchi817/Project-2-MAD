import 'package:firebase_messaging/firebase_messaging.dart';

class FcmService {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  Future<void> initialize({
    required void Function(String route, String tripId) onDeepLink,
  }) async {
    await _fcm.requestPermission(alert: true, badge: true, sound: true);

    // Handle notification tap when app is in background
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      final route = message.data['route'] ?? '/trip_hub';
      final tripId = message.data['tripId'] ?? '';
      onDeepLink(route, tripId);
    });

    // Handle notification tap when app was terminated
    final initialMsg = await _fcm.getInitialMessage();
    if (initialMsg != null) {
      final route = initialMsg.data['route'] ?? '/trip_hub';
      final tripId = initialMsg.data['tripId'] ?? '';
      onDeepLink(route, tripId);
    }
  }

  Future<void> subscribeToTrip(String tripId) =>
      _fcm.subscribeToTopic('trip_$tripId');
}
