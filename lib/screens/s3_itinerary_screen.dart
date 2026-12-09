import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/trip_models.dart';
import '../services/firestore_trip_service.dart';
import '../services/weather_service.dart';

class S3ItineraryScreen extends StatefulWidget {
  final Trip trip;
  const S3ItineraryScreen({super.key, required this.trip});

  @override
  State<S3ItineraryScreen> createState() => _S3ItineraryScreenState();
}

class _S3ItineraryScreenState extends State<S3ItineraryScreen> {
  final _tripService = FirestoreTripService();
  final _weatherService = WeatherService();
  final String _selectedDayId = 'day_1';
  WeatherReport? _weather;

  @override
  void initState() {
    super.initState();
    _loadWeather();
  }

  Future<void> _loadWeather() async {
    final report = await _weatherService.fetchForecast(tripId: widget.trip.id);
    if (mounted) setState(() => _weather = report);
  }

  String _formatMinutes(int totalMinutes) {
    final h = (totalMinutes ~/ 60) % 24;
    final m = totalMinutes % 60;
    final period = h >= 12 ? 'PM' : 'AM';
    final hour12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '$hour12:${m.toString().padLeft(2, '0')} $period';
  }

  bool _hasOverlap(List<ItineraryItem> items, int index) {
    if (index == 0) return false;
    final prev = items[index - 1];
    final curr = items[index];
    return curr.startMinutes < prev.endMinutes;
  }

  Future<void> _showAddItemDialog(int nextOrder) async {
    final titleCtrl = TextEditingController();
    final costCtrl = TextEditingController(text: '45');
    int startHour = 9 + (nextOrder * 2) % 10;
    int durationMins = 90;
    String category = 'Sightseeing';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add Activity to Day 1'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Activity Name'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: ['Sightseeing', 'Food', 'Adventure', 'Beach']
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setDialogState(() => category = v!),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  initialValue: startHour,
                  decoration: const InputDecoration(labelText: 'Start Time'),
                  items: List.generate(14, (i) => i + 7)
                      .map(
                        (h) => DropdownMenuItem(
                          value: h,
                          child: Text(_formatMinutes(h * 60)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setDialogState(() => startHour = v!),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: costCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Cost (\$)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                final newItem = ItineraryItem(
                  id: '',
                  title: titleCtrl.text.trim(),
                  category: category,
                  startMinutes: startHour * 60,
                  durationMinutes: durationMins,
                  cost: double.tryParse(costCtrl.text) ?? 0.0,
                  order: nextOrder * 100,
                );
                await _tripService.addItineraryItem(
                  tripId: widget.trip.id,
                  dayId: _selectedDayId,
                  item: newItem,
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final role = widget.trip.roles[uid] ?? 'viewer';
    final canEdit = role == 'owner' || role == 'editor';

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.trip.title),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(24),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              '${widget.trip.destination} • Role: ${role.toUpperCase()}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ),
      ),
      floatingActionButton: canEdit
          ? StreamBuilder<List<ItineraryItem>>(
              stream: _tripService.streamDayItems(
                widget.trip.id,
                _selectedDayId,
              ),
              builder: (context, snap) {
                final count = snap.data?.length ?? 0;
                return FloatingActionButton.extended(
                  onPressed: () => _showAddItemDialog(count + 1),
                  icon: const Icon(Icons.add_location_alt),
                  label: const Text('Add Activity'),
                );
              },
            )
          : null,
      body: Column(
        children: [
          if (_weather != null)
            Container(
              width: double.infinity,
              color: _weather!.isStormAlert
                  ? Colors.amber.shade200
                  : Colors.teal.shade50,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    _weather!.isStormAlert
                        ? Icons.thunderstorm
                        : Icons.wb_sunny,
                    color: _weather!.isStormAlert
                        ? Colors.deepOrange
                        : Colors.teal,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _weather!.isStale
                          ? '${_weather!.summary} (may be outdated)'
                          : _weather!.summary,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: StreamBuilder<List<ItineraryItem>>(
              stream: _tripService.streamDayItems(
                widget.trip.id,
                _selectedDayId,
              ),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = snapshot.data!;
                if (items.isEmpty) {
                  return const Center(
                    child: Text('No activities on Day 1 yet. Add one!'),
                  );
                }

                final totalCost = items.fold<double>(
                  0,
                  (sum, item) => sum + item.cost,
                );
                final overBudget = totalCost > widget.trip.budget;

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Day 1 Plan (${items.length} items)',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'Total: \$${totalCost.toStringAsFixed(0)} / \$${widget.trip.budget.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: overBudget ? Colors.red : Colors.teal,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ReorderableListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: items.length,
                        buildDefaultDragHandles: canEdit,
                        onReorder: (oldIndex, newIndex) async {
                          if (!canEdit) return;
                          if (newIndex > oldIndex) newIndex -= 1;
                          final moved = items[oldIndex];

                          int updatedOrder;
                          if (newIndex == 0) {
                            updatedOrder = items.first.order - 50;
                          } else if (newIndex >= items.length - 1) {
                            updatedOrder = items.last.order + 50;
                          } else {
                            final before = items[newIndex - 1].order;
                            final after = items[newIndex].order;
                            updatedOrder = (before + after) ~/ 2;
                          }

                          await _tripService.reorderSingleItem(
                            tripId: widget.trip.id,
                            dayId: _selectedDayId,
                            itemId: moved.id,
                            newOrder: updatedOrder,
                          );
                        },
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final overlap = _hasOverlap(items, index);

                          return Card(
                            key: ValueKey(item.id),
                            margin: const EdgeInsets.only(bottom: 10),
                            color: overlap ? Colors.red.shade50 : null,
                            child: ListTile(
                              leading: CircleAvatar(
                                child: Text('${index + 1}'),
                              ),
                              title: Text(
                                item.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${_formatMinutes(item.startMinutes)} - ${_formatMinutes(item.endMinutes)} • \$${item.cost.toStringAsFixed(0)}',
                                  ),
                                  if (overlap)
                                    const Text(
                                      '⚠️ Time overlap with previous activity!',
                                      style: TextStyle(
                                        color: Colors.red,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                ],
                              ),
                              trailing: canEdit
                                  ? Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            color: Colors.redAccent,
                                          ),
                                          onPressed: () =>
                                              _tripService.deleteItineraryItem(
                                            tripId: widget.trip.id,
                                            dayId: _selectedDayId,
                                            itemId: item.id,
                                          ),
                                        ),
                                        const Icon(Icons.drag_handle),
                                      ],
                                    )
                                  : null,
                            ),
                          );
                        },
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