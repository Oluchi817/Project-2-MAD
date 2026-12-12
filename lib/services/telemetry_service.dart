import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';

class TelemetryService {
  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  Future<void> logTripCreated(String tripId, String destination) =>
      _analytics.logEvent(
        name: 'trip_created',
        parameters: {'trip_id': tripId, 'destination': destination},
      );

  Future<void> logInviteSent(String tripId, String role) =>
      _analytics.logEvent(
        name: 'invite_sent',
        parameters: {'trip_id': tripId, 'role': role},
      );

  Future<void> logAiPlanAccepted(String tripId, String planId) =>
      _analytics.logEvent(
        name: 'ai_plan_accepted',
        parameters: {'trip_id': tripId, 'plan_id': planId},
      );

  void forceTestCrash() {
    FirebaseCrashlytics.instance.crash();
  }
}