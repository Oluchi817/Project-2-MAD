import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/trip_model.dart';
import '../services/auth_service.dart';
import '../services/remote_config_service.dart';
import '../services/telemetry_service.dart';
import 's1_auth_screen.dart';
import 's3_itinerary_screen.dart';

class S2TripsDashboard extends StatefulWidget {
  const S2TripsDashboard({super.key});

  @override
  State<S2TripsDashboard> createState() => _S2TripsDashboardState();
}

class _S2TripsDashboardState extends State<S2TripsDashboard> {
  final _db = FirebaseFirestore.instance;
  final _auth = AuthService();
  final _telemetry = TelemetryService();

  Future<void> _showCreateTripDialog(String uid) async {
    final titleCtrl = TextEditingController();
    final destCtrl = TextEditingController();
    final budgetCtrl = TextEditingController(text: '1500');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Trip'),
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
              decoration: const InputDecoration(labelText: 'Budget (USD)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final doc = _db.collection('trips').doc();
              final now = DateTime.now();
              final trip = Trip(
                id: doc.id,
                title: titleCtrl.text.trim().isEmpty
                    ? 'Tropical Getaway'
                    : titleCtrl.text.trim(),
                destination: destCtrl.text.trim().isEmpty
                    ? 'Lisbon'
                    : destCtrl.text.trim(),
                startDate: now,
                endDate: now.add(const Duration(days: 3)),
                budget: double.tryParse(budgetCtrl.text) ?? 1500.0,
                ownerId: uid,
                members: [uid],
                roles: {uid: 'owner'},
              );
              await doc.set(trip.toMap());
              await _telemetry.logTripCreated(trip.id, trip.destination);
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
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final rc = RemoteConfigService.instance;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Trips'),
        actions: [
          IconButton(
            tooltip: 'Account & Preferences',
            icon: const Icon(Icons.tune),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const S1AuthScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout),
            onPressed: _auth.signOut,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateTripDialog(uid),
        icon: const Icon(Icons.add),
        label: const Text('New Trip'),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.teal.shade50,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Text(
              'Season: ${rc.seasonalTheme} • AI Optimizer: ${rc.isAiOptimizerEnabled ? "ON" : "OFF"}',
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _db
                  .collection('trips')
                  .where('members', arrayContains: uid)
                  .orderBy('startDate')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(
                    child: Text('No trips yet. Tap "+ New Trip" to start!'),
                  );
                }
                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final trip = Trip.fromMap(
                      docs[index].data() as Map<String, dynamic>,
                      docs[index].id,
                    );
                    final role = trip.roles[uid] ?? 'viewer';
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: ListTile(
                        title: Text(trip.title),
                        subtitle: Text(
                          '${trip.destination} • \$${trip.budget.toStringAsFixed(0)} • Role: $role',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => S3ItineraryScreen(
                              tripId: trip.id,
                              currentUid: uid,
                              isViewer: role == 'viewer',
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
