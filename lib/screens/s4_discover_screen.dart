import 'package:flutter/material.dart';

import '../models/tropica_models.dart';
import '../services/discover_service.dart';

class S4DiscoverScreen extends StatefulWidget {
  final OpenTripMapDiscoverService service;
  final Future<void> Function(Activity activity)? onAddActivity;

  const S4DiscoverScreen({
    super.key,
    required this.service,
    this.onAddActivity,
  });

  @override
  State<S4DiscoverScreen> createState() => _S4DiscoverScreenState();
}

class _S4DiscoverScreenState extends State<S4DiscoverScreen> {
  final TextEditingController _locationController = TextEditingController();

  String _category = 'all';
  int _radiusMeters = 5000;

  bool _isLoading = false;
  String? _errorMessage;
  List<Activity> _activities = [];

  Future<void> _searchActivities() async {
    final location = _locationController.text.trim();

    if (location.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter a destination.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _activities = [];
    });

    try {
      final result = await widget.service.search(
        location: location,
        category: _category,
        radiusMeters: _radiusMeters,
      );

      if (!mounted) return;

      setState(() {
        _activities = result.activities;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = error.toString();
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Discover Activities')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Explore your destination',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Find attractions and activities near your trip location.',
              ),
              const SizedBox(height: 20),

              TextField(
                controller: _locationController,
                decoration: const InputDecoration(
                  labelText: 'Destination',
                  hintText: 'Example: Atlanta, Georgia',
                  prefixIcon: Icon(Icons.location_on),
                  border: OutlineInputBorder(),
                ),
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _searchActivities(),
              ),

              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Activity category',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('All activities')),
                  DropdownMenuItem(
                    value: 'culture',
                    child: Text('Culture and history'),
                  ),
                  DropdownMenuItem(
                    value: 'nature',
                    child: Text('Nature and outdoors'),
                  ),
                  DropdownMenuItem(value: 'food', child: Text('Food')),
                  DropdownMenuItem(
                    value: 'entertainment',
                    child: Text('Entertainment'),
                  ),
                  DropdownMenuItem(
                    value: 'architecture',
                    child: Text('Architecture'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _category = value;
                    });
                  }
                },
              ),

              const SizedBox(height: 12),

              DropdownButtonFormField<int>(
                initialValue: _radiusMeters,
                decoration: const InputDecoration(
                  labelText: 'Search radius',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 1000, child: Text('1 km')),
                  DropdownMenuItem(value: 5000, child: Text('5 km')),
                  DropdownMenuItem(value: 10000, child: Text('10 km')),
                  DropdownMenuItem(value: 25000, child: Text('25 km')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _radiusMeters = value;
                    });
                  }
                },
              ),

              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _searchActivities,
                  icon: const Icon(Icons.search),
                  label: const Text('Find Activities'),
                ),
              ),

              const SizedBox(height: 20),

              if (_isLoading)
                const Expanded(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_errorMessage != null)
                Expanded(
                  child: Center(
                    child: Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                )
              else if (_activities.isEmpty)
                const Expanded(
                  child: Center(
                    child: Text(
                      'Search for a destination to discover activities.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.separated(
                    itemCount: _activities.length,
                    separatorBuilder: (_, __) => const Divider(),
                    itemBuilder: (context, index) {
                      final activity = _activities[index];

                      return _buildActivityCard(activity);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActivityCard(Activity activity) {
    final categoryText = activity.kinds.isEmpty
        ? 'Activity'
        : activity.kinds.take(3).join(', ').replaceAll('_', ' ');

    final distanceText = activity.distanceMeters == null
        ? 'Distance unavailable'
        : '${(activity.distanceMeters! / 1000).toStringAsFixed(1)} km away';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              activity.name,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(categoryText),
            const SizedBox(height: 6),
            Text(distanceText),
            if (activity.description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                activity.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 8),
            Text(
              activity.cost == null
                  ? 'Cost not provided'
                  : '\$${activity.cost!.toStringAsFixed(2)}',
            ),
            if (activity.isAvailable != null)
              Text(
                activity.isAvailable!
                    ? 'Availability: Available'
                    : 'Availability: Unavailable',
              ),
            if (widget.onAddActivity != null) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: activity.isAvailable == false
                      ? null
                      : () async {
                          await widget.onAddActivity!(activity);
                        },
                  icon: const Icon(Icons.add),
                  label: const Text('Add to Trip'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
