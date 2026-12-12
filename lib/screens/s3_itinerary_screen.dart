import 's4_discover_screen.dart';
import 's5_ai_optimizer_screen.dart';
import 's6_trip_hub_screen.dart';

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
      appBar: AppBar(
        title: const Text('Itinerary Builder'),
        actions: [
          IconButton(
            tooltip: 'Discover Activities',
            icon: const Icon(Icons.explore),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const S4DiscoverScreen()),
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
    );
  }
}
