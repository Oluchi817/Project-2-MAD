import 'package:flutter/material.dart';
import '../models/itinerary_item.dart';
import '../services/itinerary_repository.dart';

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
  final ItineraryRepository _repo = ItineraryRepository();
  String _selectedDayId = 'day_1';

  bool _hasOverlap(List<ItineraryItem> items, int index) {
    final current = items[index];
    for (int i = 0; i < items.length; i++) {
      if (i != index && current.overlapsWith(items[i])) return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Itinerary Builder')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'day_1', label: Text('Day 1')),
                ButtonSegment(value: 'day_2', label: Text('Day 2')),
                ButtonSegment(value: 'day_3', label: Text('Day 3')),
              ],
              selected: {_selectedDayId},
              onSelectionChanged: (val) =>
                  setState(() => _selectedDayId = val.first),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<ItineraryItem>>(
              stream: _repo.watchDayItems(widget.tripId, _selectedDayId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = snapshot.data ?? [];
                if (items.isEmpty) {
                  return const Center(
                    child: Text('No activities yet for this day.'),
                  );
                }
                return ReorderableListView.builder(
                  buildDefaultDragHandles: !widget.isViewer,
                  itemCount: items.length,
                  onReorder: (oldIndex, newIndex) async {
                    if (widget.isViewer) return;
                    if (newIndex > oldIndex) newIndex -= 1;
                    final moved = items[oldIndex];
                    await _repo.reorderSingleItem(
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
                            ? null
                            : const Icon(Icons.drag_handle),
                        title: Text(item.title),
                        subtitle: Text(
                          overlap
                              ? '⚠️ Overlaps another activity • \$${item.cost.toStringAsFixed(0)}'
                              : 'Duration: ${item.durationMinutes}m • \$${item.cost.toStringAsFixed(0)}',
                        ),
                        trailing: Text('v${item.version}'),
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