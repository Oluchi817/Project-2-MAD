import 'package:flutter/material.dart';
import '../models/tropica_models.dart';
import '../services/discover_service.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({
    super.key,
    required this.service,
    this.initialLocation = '',
  });

  final OpenTripMapDiscoverService service;
  final String initialLocation;

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  late final TextEditingController _location;
  String _category = 'interesting_places';
  double _radiusKm = 10;
  double _maxBudget = 200;
  bool _loading = false;
  String? _error;
  bool _stale = false;
  List<Activity> _activities = [];
  List<Activity> _visible = [];

  @override
  void initState() {
    super.initState();
    _location = TextEditingController(text: widget.initialLocation);
  }

  @override
  void dispose() {
    _location.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (_location.text.trim().isEmpty) {
      setState(() => _error = 'Enter a city or destination first.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await widget.service.search(
        location: _location.text.trim(),
        category: _category,
        radiusMeters: (_radiusKm * 1000).round(),
      );

      if (!mounted) return;

      setState(() {
        _activities = result.activities;
        _visible = result.activities;
        _stale = result.isStale;
      });
      _applyBudget(_maxBudget);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _applyBudget(double maxCost) {
    setState(() {
      // Unknown prices remain visible rather than being treated as free.
      _visible = _activities
          .where((a) => a.cost == null || a.cost! <= maxCost)
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Discover Activities')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _location,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            decoration: InputDecoration(
              labelText: 'Destination',
              hintText: 'e.g. San Juan, Puerto Rico',
              prefixIcon: const Icon(Icons.location_on_outlined),
              suffixIcon: IconButton(
                onPressed: _loading ? null : _search,
                icon: const Icon(Icons.search),
              ),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),

          DropdownButtonFormField<String>(
            value: _category,
            decoration: const InputDecoration(
              labelText: 'Activity Category',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(
                value: 'interesting_places',
                child: Text('All Places'),
              ),
              DropdownMenuItem(value: 'cultural', child: Text('Culture')),
              DropdownMenuItem(value: 'natural', child: Text('Nature')),
              DropdownMenuItem(value: 'historic', child: Text('Historic')),
              DropdownMenuItem(value: 'foods', child: Text('Food')),
              DropdownMenuItem(
                value: 'architecture',
                child: Text('Architecture'),
              ),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() => _category = value);
              }
            },
          ),

          const SizedBox(height: 12),

          Text('Search Radius: ${_radiusKm.toStringAsFixed(0)} km'),

          Slider(
            value: _radiusKm,
            min: 1,
            max: 30,
            divisions: 29,
            label: '${_radiusKm.toStringAsFixed(0)} km',
            onChanged: (value) {
              setState(() => _radiusKm = value);
            },
          ),

          FilledButton.icon(
            onPressed: _loading ? null : _search,
            icon: const Icon(Icons.explore),
            label: const Text('Find Activities'),
          ),

          const SizedBox(height: 12),

          if (_loading) const LinearProgressIndicator(),

          if (_error != null)
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_error!),
                    TextButton.icon(
                      onPressed: _search,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Try Again'),
                    ),
                  ],
                ),
              ),
            ),

          if (_stale)
            const Card(
              child: ListTile(
                leading: Icon(Icons.warning_amber),
                title: Text('Showing Cached Results'),
                subtitle: Text(
                  'These results may be outdated. Verify details before booking.',
                ),
              ),
            ),

          if (_activities.isNotEmpty) ...[
            Text(
              'Budget Filter (unknown prices remain visible)',
              style: Theme.of(context).textTheme.titleSmall,
            ),

            Slider(
              value: _maxBudget,
              min: 0,
              max: 500,
              divisions: 50,
              label: '\$${_maxBudget.toStringAsFixed(0)}',
              onChanged: (value) {
                setState(() => _maxBudget = value);
                _applyBudget(value);
              },
            ),

            Text('${_visible.length} activities found'),
          ],

          if (!_loading && _error == null && _activities.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 32),
              child: Center(
                child: Text('Search a destination to discover places.'),
              ),
            ),

          if (_visible.isEmpty && _activities.isNotEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'No activities match these filters. Try a larger budget or radius.',
              ),
            ),

          ..._visible.map(_activityCard),
        ],
      ),
    );
  }

  Widget _activityCard(Activity activity) {
    final status = activity.isAvailable == true
        ? 'Available'
        : activity.isAvailable == false
            ? 'Reported unavailable'
            : 'Verify availability';

    return Card(
      margin: const EdgeInsets.only(top: 10),
      child: ListTile(
        leading: const CircleAvatar(
          child: Icon(Icons.place_outlined),
        ),
        title: Text(activity.name),
        subtitle: Text(
          '${activity.kinds.replaceAll('_', ' ')}\n'
          '${activity.cost == null ? 'Price unavailable' : '\$${activity.cost!.toStringAsFixed(2)}'}'
          ' · $status'
          '${activity.distanceMeters == null ? '' : ' · ${(activity.distanceMeters! / 1000).toStringAsFixed(1)} km away'}',
        ),
        isThreeLine: true,
        trailing: activity.isStale
            ? const Icon(Icons.history, color: Colors.orange)
            : const Icon(Icons.chevron_right),
      ),
    );
  }
}