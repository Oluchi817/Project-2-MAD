import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/trip_models.dart';
import '../services/auth_service.dart';
import '../services/remote_config_service.dart';
import 's1_auth_screen.dart';
import 's3_itinerary_screen.dart';

class S2TripsDashboard extends StatelessWidget {
  const S2TripsDashboard({super.key});

  Future<void> _showCreateTripDialog(BuildContext context, User user) async {
    final titleCtrl = TextEditingController();
    final destCtrl = TextEditingController();
    final budgetCtrl = TextEditingController(text: '1200');
    DateTime startDate = DateTime.now().add(const Duration(days: 14));

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create New Trip'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Trip Title'),
            ),
            TextField(
              controller: destCtrl,
              decoration: const InputDecoration(labelText: 'Destination'),
            ),
            TextField(
              controller: budgetCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Budget (\$)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (titleCtrl.text.trim().isEmpty) return;
              final tripRef =
                  FirebaseFirestore.instance.collection('trips').doc();
              final trip = Trip(
                id: tripRef.id,
                title: titleCtrl.text.trim(),
                destination: destCtrl.text.trim().isEmpty
                    ? 'San Juan, PR'
                    : destCtrl.text.trim(),
                startDate: startDate,
                endDate: startDate.add(const Duration(days: 3)),
                budget: double.tryParse(budgetCtrl.text) ?? 1200.0,
                ownerId: user.uid,
                members: [user.uid],
                roles: {user.uid: 'owner'},
              );
              await tripRef.set(trip.toMap());
              // Create default Day 1 subcollection doc
              await tripRef.collection('days').doc('day_1').set({
                'dayNumber': 1,
                'label': 'Day 1',
              });
              await FirebaseAnalytics.instance.logEvent(
                name: 'trip_created',
                parameters: {'destination': trip.destination},
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;
    final rc = RemoteConfigService.instance;

    // Requires composite index on trips: members (Array) + startDate (Asc)
    final tripsQuery = FirebaseFirestore.instance
        .collection('trips')
        .where('members', arrayContains: user.uid)
        .orderBy('startDate');

    return Scaffold(
      appBar: AppBar(
        title: Text('My Trips (${rc.seasonalTheme.toUpperCase()})'),
        actions: [
          IconButton(
            tooltip: 'Private Preferences',
            icon: const Icon(Icons.tune),
            onPressed: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (_) => PrivatePreferencesSheet(uid: user.uid),
            ),
          ),
          IconButton(
            tooltip: 'Verify Crashlytics Test Crash',
            icon: const Icon(Icons.bug_report_outlined),
            onPressed: () => FirebaseCrashlytics.instance.crash(),
          ),
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout),
            onPressed: () => AuthService().signOut(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateTripDialog(context, user),
        icon: const Icon(Icons.add),
        label: const Text('New Trip'),
      ),
      body: StreamBuilder<QuerySnapshot>>(
        stream: tripsQuery.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Error loading trips: ${snapshot.error}'),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final trips = snapshot.data!.docs.map(Trip.fromDoc).toList();
          if (trips.isEmpty) {
            return const Center(
              child: Text('No trips yet. Tap "+ New Trip" to start planning!'),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: trips.length,
            itemBuilder: (context, i) {
              final trip = trips[i];
              final role = trip.roles[user.uid] ?? 'viewer';
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  title: Text(
                    trip.title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${trip.destination} • ${DateFormat.yMMMd().format(trip.startDate)} • Budget: \$${trip.budget.toStringAsFixed(0)}',
                  ),
                  trailing: Chip(label: Text(role.toUpperCase())),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => S3ItineraryScreen(trip: trip),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}