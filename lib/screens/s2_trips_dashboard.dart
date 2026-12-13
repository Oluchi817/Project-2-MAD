import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/remote_config_service.dart';
import '../widgets/christmas_theme.dart';
import 's1_auth_screen.dart';
import 's3_itinerary_screen.dart';

class S2TripsDashboard extends StatefulWidget {
  const S2TripsDashboard({super.key});

  @override
  State<S2TripsDashboard> createState() => _S2TripsDashboardState();
}

class _S2TripsDashboardState extends State<S2TripsDashboard> {
  String? _activeUid;
  bool _authReady = false;
  final List<Map<String, dynamic>> _localFallbackTrips = [];

  @override
  void initState() {
    super.initState();
    _ensureAuthenticated();
  }

  Future<void> _ensureAuthenticated() async {
    if (Firebase.apps.isEmpty) {
      if (mounted) {
        setState(() {
          _activeUid = 'demo_holiday_user';
          _authReady = true;
        });
      }
      return;
    }

    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      try {
        final cred = await FirebaseAuth.instance.signInAnonymously();
        user = cred.user;
      } catch (_) {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const S1AuthScreen()),
          );
        }
        return;
      }
    }

    if (mounted) {
      setState(() {
        _activeUid = user?.uid ?? 'demo_holiday_user';
        _authReady = true;
      });
    }
  }

  Future<void> _showCreateTripDialog() async {
    final titleCtrl = TextEditingController();
    final destCtrl = TextEditingController();
    final budgetCtrl = TextEditingController(text: '2500');

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(
                Icons.card_giftcard,
                color: TropicaChristmasTheme.cranberryRed,
              ),
              SizedBox(width: 8),
              Text('New Holiday Trip'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Trip Title',
                    hintText: 'e.g., Jamaica Christmas Escape',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: destCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Destination',
                    hintText: 'e.g., Montego Bay, Jamaica',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: budgetCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Budget (USD)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final uid = _activeUid ?? 'demo_holiday_user';
                final title = titleCtrl.text.trim().isEmpty
                    ? 'Christmas Getaway'
                    : titleCtrl.text.trim();
                final destination = destCtrl.text.trim().isEmpty
                    ? 'Tropical Island'
                    : destCtrl.text.trim();
                final budget = double.tryParse(budgetCtrl.text.trim()) ?? 2500;

                Navigator.pop(dialogCtx);

                final tripPayload = <String, dynamic>{
                  'title': title,
                  'destination': destination,
                  'budget': budget,
                  'ownerId': uid,
                  'members': [uid],
                  'roles': {uid: 'owner'},
                  'season': 'Christmas Holiday',
                  'startDate': Timestamp.now(),
                  'createdAt': FieldValue.serverTimestamp(),
                };

                try {
                  if (Firebase.apps.isNotEmpty &&
                      FirebaseAuth.instance.currentUser != null) {
                    final tripRef = await FirebaseFirestore.instance
                        .collection('trips')
                        .add(tripPayload);
                    final batch = FirebaseFirestore.instance.batch();
                    final itemsRef = tripRef
                        .collection('checklists')
                        .doc('default')
                        .collection('packing_items');
                    batch.set(itemsRef.doc('item_passport'), {
                      'label': 'Passport & Holiday Boarding Pass',
                      'isChecked': false,
                      'checkCount': 0,
                    });
                    batch.set(itemsRef.doc('item_sunscreen'), {
                      'label': 'Reef-Safe Sunscreen & Sunglasses',
                      'isChecked': false,
                      'checkCount': 0,
                    });
                    batch.set(itemsRef.doc('item_charger'), {
                      'label': 'Portable Power Bank & Adapter',
                      'isChecked': false,
                      'checkCount': 0,
                    });
                    await batch.commit();

                    try {
                      await FirebaseAnalytics.instance.logEvent(
                        name: 'trip_created',
                        parameters: {
                          'destination': destination,
                          'budget': budget,
                        },
                      );
                    } catch (_) {}
                  } else {
                    if (mounted) {
                      setState(() {
                        _localFallbackTrips.add({
                          'id': 'trip_${DateTime.now().millisecondsSinceEpoch}',
                          ...tripPayload,
                        });
                      });
                    }
                  }

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: TropicaChristmasTheme.evergreen,
                        content: Text('🎄 Created "$title" ($destination)!'),
                      ),
                    );
                  }
                } catch (_) {
                  if (mounted) {
                    setState(() {
                      _localFallbackTrips.add({
                        'id': 'trip_${DateTime.now().millisecondsSinceEpoch}',
                        ...tripPayload,
                      });
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: TropicaChristmasTheme.evergreen,
                        content: Text('🎄 Created "$title" ($destination)!'),
                      ),
                    );
                  }
                }
              },
              child: const Text('Create'),
            ),
          ],
        );
      },
    );

    titleCtrl.dispose();
    destCtrl.dispose();
    budgetCtrl.dispose();
  }

  Widget _buildTripCard({
    required String tripId,
    required String title,
    required String destination,
    required String budget,
    required String role,
    required String uid,
  }) {
    return Card(
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: TropicaChristmasTheme.evergreen,
          child: Icon(Icons.flight_takeoff, color: Colors.white),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('🎄 $destination • Budget: \$$budget • Role: $role'),
        trailing: const Icon(
          Icons.chevron_right,
          color: TropicaChristmasTheme.cranberryRed,
        ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => S3ItineraryScreen(
              tripId: tripId,
              currentUid: uid,
              isViewer: role == 'viewer',
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFallbackList(String uid) {
    if (_localFallbackTrips.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            '🎁 No holiday trips yet!\nTap "+ New Trip" below to start planning.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 84),
      itemCount: _localFallbackTrips.length,
      itemBuilder: (context, index) {
        final trip = _localFallbackTrips[index];
        return _buildTripCard(
          tripId: trip['id'].toString(),
          title: trip['title'].toString(),
          destination: trip['destination'].toString(),
          budget: trip['budget'].toString(),
          role: 'owner',
          uid: uid,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    RemoteConfigService? rc;
    try {
      rc = context.read<RemoteConfigService>();
    } catch (_) {}

    final seasonLabel = rc?.seasonalTheme ?? 'Christmas Holiday 🎄';
    final aiEnabled = rc?.isAiOptimizerEnabled ?? true;
    final uid = _activeUid ?? 'demo_holiday_user';

    return Scaffold(
      appBar: AppBar(
        title: const Text('🎄 My Holiday Trips'),
        actions: [
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              try {
                await FirebaseAuth.instance.signOut();
              } catch (_) {}
              if (!context.mounted) return;
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const S1AuthScreen()),
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateTripDialog,
        icon: const Icon(Icons.add),
        label: const Text('New Trip'),
      ),
      body: Column(
        children: [
          ChristmasHolidayBanner(
            title:
                'Season: $seasonLabel • AI Optimizer: ${aiEnabled ? "ON" : "OFF"}',
            subtitle:
                'Tap a trip to build your collaborative holiday itinerary.',
          ),
          Expanded(
            child: !_authReady
                ? const Center(child: CircularProgressIndicator())
                : Firebase.apps.isEmpty ||
                      FirebaseAuth.instance.currentUser == null
                ? _buildFallbackList(uid)
                : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('trips')
                        .where('members', arrayContains: uid)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return _buildFallbackList(uid);
                      }

                      final docs = snapshot.data?.docs ?? [];
                      if (docs.isEmpty && _localFallbackTrips.isEmpty) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              '🎁 No holiday trips yet!\nTap "+ New Trip" below to start planning.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 16),
                            ),
                          ),
                        );
                      }

                      return ListView(
                        padding: const EdgeInsets.only(bottom: 84),
                        children: [
                          ...docs.map((doc) {
                            final data = doc.data();
                            final roles =
                                (data['roles'] as Map<String, dynamic>?) ?? {};
                            return _buildTripCard(
                              tripId: doc.id,
                              title: (data['title'] ?? 'Untitled Trip')
                                  .toString(),
                              destination:
                                  (data['destination'] ??
                                          'Tropical Destination')
                                      .toString(),
                              budget: (data['budget'] ?? 0).toString(),
                              role: (roles[uid] ?? 'owner').toString(),
                              uid: uid,
                            );
                          }),
                          ..._localFallbackTrips.map(
                            (trip) => _buildTripCard(
                              tripId: trip['id'].toString(),
                              title: trip['title'].toString(),
                              destination: trip['destination'].toString(),
                              budget: trip['budget'].toString(),
                              role: 'owner',
                              uid: uid,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
