import 'package:flutter/material.dart';
import '../models/tropica_models.dart';
import '../services/trip_optimizer.dart';

class TripOptimizerScreen extends StatefulWidget {
  const TripOptimizerScreen({
    super.key,
    required this.candidates,
    required this.optimizer,
    required this.baseline,
    this.initialBudget = 500,
    this.initialPreferences = const {'nature', 'food', 'culture'},
  });

  final List<PlanActivity> candidates;
  final TripOptimizer optimizer;
  final RuleBasedTripOptimizer baseline;
  final double initialBudget;
  final Set<String> initialPreferences;

  @override
  State<TripOptimizerScreen> createState() =>
      _TripOptimizerScreenState();
}

class _TripOptimizerScreenState extends State<TripOptimizerScreen> {
  late double _budget;
  late Set<String> _preferences;

  List<TripPlan> _plans = [];
  bool _loading = false;
  String? _message;
  bool _usedFallback = false;

  @override
  void initState() {
    super.initState();
    _budget = widget.initialBudget;
    _preferences = {...widget.initialPreferences};
  }

  Future<void> _generate() async {
    setState(() {
      _loading = true;
      _message = null;
      _usedFallback = false;
    });

    try {
      final result = await widget.optimizer
          .optimize(
            candidates: widget.candidates,
            budget: _budget,
            preferences: _preferences,
          )
          .timeout(const Duration(seconds: 20));

      if (result.isEmpty) {
        throw Exception('The optimizer returned no plans.');
      }

      if (!mounted) return;
      setState(() => _plans = result);
    } catch (e) {
      try {
        final fallback = await widget.baseline.optimize(
          candidates: widget.candidates,
          budget: _budget,
          preferences: _preferences,
        );

        if (!mounted) return;

        setState(() {
          _plans = fallback;
          _usedFallback = true;
          _message =
              'AI optimization was unavailable. Showing rule-based plans instead.';
        });
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _message = 'Unable to generate a plan. Please try again.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const options = [
      'nature',
      'food',
      'culture',
      'adventure',
      'relaxation',
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Trip Optimizer'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Set Your Group Constraints',
            style: Theme.of(context).textTheme.titleLarge,
          ),

          const SizedBox(height: 12),

          Text('Trip Budget: \$${_budget.toStringAsFixed(0)}'),

          Slider(
            value: _budget,
            min: 50,
            max: 3000,
            divisions: 59,
            onChanged: (value) {
              setState(() => _budget = value);
            },
          ),

          Text(
            'Group Interests',
            style: Theme.of(context).textTheme.titleMedium,
          ),

          Wrap(
            spacing: 8,
            children: options.map((option) {
              final selected = _preferences.contains(option);

              return FilterChip(
                label: Text(
                  option[0].toUpperCase() + option.substring(1),
                ),
                selected: selected,
                onSelected: (value) {
                  setState(() {
                    if (value) {
                      _preferences.add(option);
                    } else {
                      _preferences.remove(option);
                    }
                  });
                },
              );
            }).toList(),
          ),

          const SizedBox(height: 12),

          FilledButton.icon(
            onPressed: _loading ? null : _generate,
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Generate Itinerary Options'),
          ),

          if (_loading) const LinearProgressIndicator(),

          if (_message != null)
            Card(
              child: ListTile(
                leading: Icon(
                  _usedFallback ? Icons.info_outline : Icons.warning,
                ),
                title: Text(_message!),
              ),
            ),

          if (_plans.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Compare Your Plans',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            ..._plans.map(_planCard),
          ],
        ],
      ),
    );
  }

  Widget _planCard(TripPlan plan) {
    final fallback = _usedFallback || plan.isFallback;

    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    plan.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (fallback)
                  const Chip(
                    avatar: Icon(Icons.rule, size: 16),
                    label: Text('Rule-based'),
                  ),
              ],
            ),

            const SizedBox(height: 8),

            Wrap(
              spacing: 8,
              children: [
                Chip(
                  label: Text(
                    'Cost \$${plan.totalCost.toStringAsFixed(2)}',
                  ),
                ),
                Chip(
                  label: Text(
                    'Coverage ${(plan.preferenceCoverage * 100).round()}%',
                  ),
                ),
                Chip(
                  label: Text(
                    plan.feasible ? 'Feasible' : 'Needs changes',
                  ),
                  backgroundColor: plan.feasible
                      ? Colors.green.shade100
                      : Colors.orange.shade100,
                ),
              ],
            ),

            Text(plan.explanation),

            const Divider(),

            if (plan.activities.isEmpty)
              const Text(
                'No feasible activities found for these constraints.',
              )
            else
              ...plan.activities.map(
                (activity) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event_available),
                  title: Text(activity.name),
                  subtitle: Text(
                    'Day ${activity.day} · '
                    '${_time(activity.startMinutes)} · '
                    '${activity.durationMinutes} min',
                  ),
                  trailing: Text(
                    '\$${activity.cost.toStringAsFixed(0)}',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _time(int minutes) {
    final hour = minutes ~/ 60;
    final minute = minutes % 60;

    final suffix = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;

    return '$displayHour:${minute.toString().padLeft(2, '0')} $suffix';
  }
}