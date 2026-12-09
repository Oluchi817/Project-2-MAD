import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class TripHubScreen extends StatefulWidget {
  const TripHubScreen({
    super.key,
    required this.tripId,
    required this.currentUid,
  });

  final String tripId;
  final String currentUid;

  @override
  State<TripHubScreen> createState() => _TripHubScreenState();
}

class _TripHubScreenState extends State<TripHubScreen> {
  final _firestore = FirebaseFirestore.instance;
  final _storage = FirebaseStorage.instance;
  final _picker = ImagePicker();
  final _packingController = TextEditingController();

  double? _uploadProgress;
  String? _uploadError;

  DocumentReference<Map<String, dynamic>> get _trip =>
      _firestore.collection('trips').doc(widget.tripId);

  CollectionReference<Map<String, dynamic>> get _members =>
      _trip.collection('members');

  CollectionReference<Map<String, dynamic>> get _packing =>
      _trip.collection('packing_items');

  CollectionReference<Map<String, dynamic>> get _checklists =>
      _trip.collection('checklists');

  @override
  void dispose() {
    _packingController.dispose();
    super.dispose();
  }

  Future<String> _role() async {
    final member = await _members.doc(widget.currentUid).get();

    if (member.exists) {
      return (member.data()?['role'] ?? 'viewer').toString();
    }

    final trip = await _trip.get();
    final roles = trip.data()?['roles'];

    if (roles is Map && roles[widget.currentUid] != null) {
      return roles[widget.currentUid].toString();
    }

    return 'viewer';
  }

  Future<void> _addPackingItem() async {
    final name = _packingController.text.trim();

    if (name.isEmpty) return;

    final role = await _role();
    if (role == 'viewer') return;

    final ref = _packing.doc();

    await ref.set({
      'name': name,
      'checked': false,
      'assignedTo': null,
      'createdBy': widget.currentUid,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    _packingController.clear();
  }

  Future<void> _togglePacking(
    String itemId,
    bool checked,
  ) async {
    final role = await _role();
    if (role == 'viewer') return;

    final ref = _packing.doc(itemId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);

      if (!snapshot.exists) return;

      transaction.update(ref, {
        'checked': checked,
        'updatedAt': FieldValue.serverTimestamp(),
        'lastUpdatedBy': widget.currentUid,
      });
    });
  }

  Future<void> _toggleChecklistItem(
    DocumentReference<Map<String, dynamic>> ref,
    bool completed,
  ) async {
    final role = await _role();
    if (role == 'viewer') return;

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);

      if (!snapshot.exists) return;

      transaction.update(ref, {
        'completed': completed,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // Prevents an outdated edit from silently overwriting a newer version.
  Future<bool> updateItineraryItem({
    required String itemId,
    required int expectedVersion,
    required Map<String, dynamic> changes,
  }) async {
    final role = await _role();

    if (role == 'viewer') {
      throw StateError('Viewers cannot edit this trip.');
    }

    final ref = _trip.collection('itinerary_items').doc(itemId);

    return _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);

      if (!snapshot.exists) {
        throw StateError('Itinerary item no longer exists.');
      }

      final currentVersion =
          (snapshot.data()?['version'] as num?)?.toInt() ?? 0;

      if (currentVersion != expectedVersion) {
        return false;
      }

      transaction.update(ref, {
        ...changes,
        'version': currentVersion + 1,
        'updatedAt': FieldValue.serverTimestamp(),
        'lastUpdatedBy': widget.currentUid,
      });

      return true;
    });
  }

  Future<void> _uploadCover() async {
    final role = await _role();
    if (role != 'owner') return;

    final image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1600,
    );

    if (image == null) return;

    final file = File(image.path);

    final ref = _storage.ref(
      'trip_covers/${widget.tripId}/cover.jpg',
    );

    final task = ref.putFile(
      file,
      SettableMetadata(contentType: 'image/jpeg'),
    );

    task.snapshotEvents.listen((snapshot) {
      if (!mounted) return;

      setState(() {
        _uploadProgress = snapshot.totalBytes == 0
            ? 0
            : snapshot.bytesTransferred / snapshot.totalBytes;
      });
    });

    try {
      await task;

      final url = await ref.getDownloadURL();

      await _trip.update({
        'coverImageUrl': url,
      });

      if (mounted) {
        setState(() => _uploadProgress = null);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _uploadProgress = null;
          _uploadError = 'Cover upload failed: $e';
        });
      }
    }
  }

  Future<void> _inviteMember() async {
    final role = await _role();
    if (role != 'owner') return;

    final controller = TextEditingController();

    final email = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Invite a Traveler'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Email Address',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context, controller.text.trim());
            },
            child: const Text('Create Invite'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (email == null || email.isEmpty) return;

    // A Cloud Function should validate and send this invitation.
    await _trip.collection('invites').add({
      'email': email,
      'role': 'editor',
      'createdBy': widget.currentUid,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trip Hub'),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _trip.snapshots(),
        builder: (context, tripSnapshot) {
          if (tripSnapshot.hasError) {
            return Center(
              child: Text('Trip error: ${tripSnapshot.error}'),
            );
          }

          if (!tripSnapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final data = tripSnapshot.data!.data() ?? {};
          final title = (data['name'] ?? 'Your shared trip').toString();
          final cover = data['coverImageUrl']?.toString();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (cover != null && cover.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.network(
                    cover,
                    height: 170,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                )
              else
                Container(
                  height: 130,
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.landscape,
                    size: 52,
                  ),
                ),

              const SizedBox(height: 8),

              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Upload Trip Cover',
                    onPressed: _uploadCover,
                    icon: const Icon(Icons.add_a_photo_outlined),
                  ),
                ],
              ),

              if (_uploadProgress != null)
                LinearProgressIndicator(value: _uploadProgress),

              if (_uploadError != null)
                Text(
                  _uploadError!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),

              const SizedBox(height: 12),

              _sectionHeader(
                context,
                'Trip Members',
                trailing: IconButton(
                  tooltip: 'Invite Member',
                  onPressed: _inviteMember,
                  icon: const Icon(Icons.person_add_alt_1),
                ),
              ),

              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _members.snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Text(
                      'Could not load members: ${snapshot.error}',
                    );
                  }

                  if (!snapshot.hasData) {
                    return const LinearProgressIndicator();
                  }

                  if (snapshot.data!.docs.isEmpty) {
                    return const Text(
                      'No member records yet. Check your trip membership schema.',
                    );
                  }

                  return Column(
                    children: snapshot.data!.docs.map((doc) {
                      final member = doc.data();

                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const CircleAvatar(
                          child: Icon(Icons.person),
                        ),
                        title: Text(
                          (member['displayName'] ??
                                  member['email'] ??
                                  doc.id)
                              .toString(),
                        ),
                        subtitle: Text(
                          (member['email'] ?? '').toString(),
                        ),
                        trailing: Chip(
                          label: Text(
                            (member['role'] ?? 'viewer').toString(),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),

              const Divider(height: 28),

              _sectionHeader(context, 'Shared Packing List'),

              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _packingController,
                      decoration: const InputDecoration(
                        hintText: 'Add an item',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => _addPackingItem(),
                    ),
                  ),
                  IconButton(
                    onPressed: _addPackingItem,
                    icon: const Icon(Icons.add_circle),
                  ),
                ],
              ),

              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _packing.orderBy('name').snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Text(
                      'Packing list error: ${snapshot.error}',
                    );
                  }

                  if (!snapshot.hasData) {
                    return const LinearProgressIndicator();
                  }

                  return Column(
                    children: snapshot.data!.docs.map((doc) {
                      final item = doc.data();

                      return CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: item['checked'] == true,
                        title: Text(
                          (item['name'] ?? '').toString(),
                        ),
                        subtitle: item['assignedTo'] == null
                            ? null
                            : Text(
                                'Assigned to ${item['assignedTo']}',
                              ),
                        onChanged: (value) {
                          _togglePacking(doc.id, value ?? false);
                        },
                      );
                    }).toList(),
                  );
                },
              ),

              const Divider(height: 28),

              _sectionHeader(context, 'Reusable Checklists'),

              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _checklists.snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Text(
                      'Checklist error: ${snapshot.error}',
                    );
                  }

                  if (!snapshot.hasData) {
                    return const LinearProgressIndicator();
                  }

                  if (snapshot.data!.docs.isEmpty) {
                    return const Text('No checklists created yet.');
                  }

                  return Column(
                    children: snapshot.data!.docs.map((listDoc) {
                      final list = listDoc.data();

                      return ExpansionTile(
                        title: Text(
                          (list['title'] ?? 'Checklist').toString(),
                        ),
                        children: [
                          StreamBuilder<
                              QuerySnapshot<Map<String, dynamic>>>(
                            stream: _checklists
                                .doc(listDoc.id)
                                .collection('items')
                                .snapshots(),
                            builder: (context, itemSnapshot) {
                              if (!itemSnapshot.hasData) {
                                return const LinearProgressIndicator();
                              }

                              return Column(
                                children:
                                    itemSnapshot.data!.docs.map((itemDoc) {
                                  final item = itemDoc.data();

                                  return CheckboxListTile(
                                    value: item['completed'] == true,
                                    title: Text(
                                      (item['title'] ?? '').toString(),
                                    ),
                                    onChanged: (value) {
                                      _toggleChecklistItem(
                                        _checklists
                                            .doc(listDoc.id)
                                            .collection('items')
                                            .doc(itemDoc.id),
                                        value ?? false,
                                      );
                                    },
                                  );
                                }).toList(),
                              );
                            },
                          ),

                          TextButton(
                            onPressed: () async {
                              final role = await _role();
                              if (role == 'viewer') return;

                              final items = await _checklists
                                  .doc(listDoc.id)
                                  .collection('items')
                                  .get();

                              final batch = _firestore.batch();

                              for (final item in items.docs) {
                                batch.update(item.reference, {
                                  'completed': false,
                                  'updatedAt':
                                      FieldValue.serverTimestamp(),
                                });
                              }

                              await batch.commit();
                            },
                            child: const Text('Reset Checklist'),
                          ),
                        ],
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _sectionHeader(
    BuildContext context,
    String title, {
    Widget? trailing,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        if (trailing != null) trailing,
      ],
    );
  }
}