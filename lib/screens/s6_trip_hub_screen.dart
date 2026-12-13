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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Trip Hub (${widget.userRole.toUpperCase()})'),
      ),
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
                  return const Center(child: Text('No packing items yet.'));
                }
                return ListView.builder(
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
