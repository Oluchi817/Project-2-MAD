import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../models/itinerary_item.dart';
import '../services/discover_service.dart';
import '../services/itinerary_repository.dart';
import 's4_discover_screen.dart';
import 's5_ai_optimizer_screen.dart';
import 's6_trip_hub_screen.dart';

class S3ItineraryScreen extends StatefulWidget {
  final String tripId;
  final String currentUid;
  final bool isViewer;

  const S3ItineraryScreen({
    super.key,
    required this.tripId,
    required this.currentUid,
    this.isViewer = false,
  });

  @override
  State<S3ItineraryScreen> createState() => _S3ItineraryScreenState();
}

class _S3ItineraryScreenState extends State<S3ItineraryScreen> {
  ItineraryRepository? get _repo =>
      Firebase.apps.isNotEmpty ? ItineraryRepository() : null;
  final String _selectedDayId = 'day_1';

  bool _hasOverlap(List<ItineraryItem> items, int index) {
    if (index <= 0) return false;
    return items[index - 1].overlapsWith(items[index]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Itinerary Builder'),
        actions: [
          IconButton(
            tooltip: 'Discover Activities',
            icon: const Icon(Icons.explore),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (discoverCtx) => S4DiscoverScreen(
                  service: OpenTripMapDiscoverService(
                    apiKey: 'demo_opentripmap_key',
                  ),
                  onAddActivity: (activity) async {
                    await FirebaseFirestore.instance
                        .collection('trips')
                        .doc(widget.tripId)
                        .collection('days')
                        .doc('day_1')
                        .collection('items')
                        .add({
                          'title': activity.name,
                          'activityId': activity.id,
                          'startMinutes': 600,
                          'durationMinutes': 90,
                          'cost': activity.cost ?? 25.0,
                          'order': 99,
                          'version': 1,
                        });
                    if (discoverCtx.mounted) {
                      Navigator.pop(discoverCtx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Added "${activity.name}" to Day 1!'),
                        ),
                      );
                    }
                  },
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'AI Optimizer',
            icon: const Icon(Icons.auto_awesome),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => S5AiOptimizerScreen(
                  tripId: widget.tripId,
                  currentItems: const [],
                  maxBudget: 1500,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Trip Hub & Packing',
            icon: const Icon(Icons.group),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => S6TripHubScreen(
                  tripId: widget.tripId,
                  checklistId: 'default_list',
                  currentUid: widget.currentUid,
                  userRole: widget.isViewer ? 'viewer' : 'owner',
                ),
              ),
            ),
          ),
        ],
      ),
      body: StreamBuilder<List<ItineraryItem>>(
        stream:
            _repo?.watchDayItems(widget.tripId, _selectedDayId) ??
            Stream.value(const <ItineraryItem>[]),
        builder: (context, snapshot) {
          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return Center(
              child: Text(
                widget.isViewer
                    ? 'Viewer mode: No itinerary items yet.'
                    : 'No activities yet. Tap + or Discover to add one.',
              ),
            );
          }

          return ReorderableListView.builder(
            itemCount: items.length,
            buildDefaultDragHandles: !widget.isViewer,
            onReorder: (oldIndex, newIndex) async {
              if (widget.isViewer) return;
              if (newIndex > oldIndex) newIndex -= 1;
              final moved = items[oldIndex];
              await _repo?.reorderSingleItem(
                tripId: widget.tripId,
                dayId: _selectedDayId,
                itemId: moved.id,
                newOrder: newIndex,
                updatedByUid: widget.currentUid,
              );
            },
            itemBuilder: (context, index) {
              final item = items[index];
              final overlap = _hasOverlap(items, index);
              return Card(
                key: ValueKey(item.id),
                color: overlap ? Colors.orange.shade50 : null,
                child: ListTile(
                  leading: widget.isViewer
                      ? const Icon(Icons.lock_outline)
                      : const Icon(Icons.drag_handle),
                  title: Text(item.title),
                  subtitle: Text(
                    overlap
                        ? '⚠️ Overlaps previous item • \$${item.cost.toStringAsFixed(0)}'
                        : '${item.durationMinutes} min • \$${item.cost.toStringAsFixed(0)}',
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
