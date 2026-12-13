import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/checklist_model.dart';
import '../services/collab_sync_service.dart';

class S6TripHubScreen extends StatefulWidget {
  final String tripId;
  final String checklistId;
  final String currentUid;
  final String userRole; // 'owner' | 'editor' | 'viewer'

  const S6TripHubScreen({
    super.key,
    required this.tripId,
    required this.checklistId,
    required this.currentUid,
    required this.userRole,
  });

  @override
  State<S6TripHubScreen> createState() => _S6TripHubScreenState();
}

class _S6TripHubScreenState extends State<S6TripHubScreen> {
  final CollabSyncService _syncService = CollabSyncService();
  String? _syncStatusBanner;

  bool get _canEdit =>
      widget.userRole == 'owner' || widget.userRole == 'editor';

  Future<void> _addPackingItemDialog() async {
    final ctrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Packing Item'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Item Name',
            hintText: 'e.g., Snorkel Gear or Rain Jacket',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final label = ctrl.text.trim();
              Navigator.pop(ctx);
              if (label.isEmpty) return;
              await FirebaseFirestore.instance
                  .collection('trips')
                  .doc(widget.tripId)
                  .collection('checklists')
                  .doc(widget.checklistId)
                  .collection('packing_items')
                  .add({'label': label, 'isChecked': false, 'checkCount': 0});
              if (mounted) {
                setState(() {
                  _syncStatusBanner = 'Synced • Added "$label"';
                });
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
    ctrl.dispose();
  }

  Future<void> _seedStarterItems() async {
    final itemsRef = FirebaseFirestore.instance
        .collection('trips')
        .doc(widget.tripId)
        .collection('checklists')
        .doc(widget.checklistId)
        .collection('packing_items');
    final batch = FirebaseFirestore.instance.batch();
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
    if (mounted) {
      setState(() {
        _syncStatusBanner = 'Synced • Loaded starter holiday packing list';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Trip Hub (${widget.userRole.toUpperCase()})'),
        actions: [
          if (_canEdit)
            IconButton(
              tooltip: 'Load Starter Items',
              icon: const Icon(Icons.playlist_add_check),
              onPressed: _seedStarterItems,
            ),
        ],
      ),
      floatingActionButton: _canEdit
          ? FloatingActionButton.extended(
              onPressed: _addPackingItemDialog,
              icon: const Icon(Icons.add),
              label: const Text('Add Packing Item'),
            )
          : null,
      body: Column(
        children: [
          if (!_canEdit)
            Container(
              width: double.infinity,
              color: Colors.amber.shade100,
              padding: const EdgeInsets.all(10),
              child: const Text(
                'View-only access: Ask the trip owner for Editor permissions to modify items.',
              ),
            ),
          if (_syncStatusBanner != null)
            Container(
              width: double.infinity,
              color: Colors.teal.shade50,
              padding: const EdgeInsets.all(10),
              child: Text(_syncStatusBanner!),
            ),
          Expanded(
            child: StreamBuilder<List<PackingItem>>(
              stream: _syncService.watchPackingItems(
                widget.tripId,
                widget.checklistId,
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = snapshot.data ?? [];
                if (items.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('No packing items yet.'),
                        if (_canEdit) ...[
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: _seedStarterItems,
                            icon: const Icon(Icons.auto_fix_high),
                            label: const Text('Load Starter Packing List'),
                          ),
                        ],
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 84),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return CheckboxListTile(
                      title: Text(item.label),
                      subtitle: Text('Checks recorded: ${item.checkCount}'),
                      value: item.isChecked,
                      onChanged: _canEdit
                          ? (checked) async {
                              if (checked == null) return;
                              await _syncService.togglePackingItemOnce(
                                tripId: widget.tripId,
                                checklistId: widget.checklistId,
                                itemId: item.id,
                                targetChecked: checked,
                                userUid: widget.currentUid,
                              );
                              setState(() {
                                _syncStatusBanner =
                                    'Synced • Updated "${item.label}"';
                              });
                            }
                          : null, // Test T3: disabled for viewers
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
