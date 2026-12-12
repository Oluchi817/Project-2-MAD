import 'package:flutter/material.dart';
import '../models/tropica_models.dart';
import '../services/trip_optimizer.dart';

class S5AIOptimizerScreen extends StatefulWidget {
  final List<PlanActivity> candidates;
  final TripOptimizer optimizer;

  S5AIOptimizerScreen({
    super.key,
    required this.candidates,
    TripOptimizer? optimizer,
  }) : optimizer = optimizer ?? RuleBasedTripOptimizer();

  @override
  State<S5AIOptimizerScreen> createState() =>
      _S5AIOptimizerScreenState();
}

class _S5AIOptimizerScreenState
    extends State<S5AIOptimizerScreen> {
  final TextEditingController _budgetController =
      TextEditingController(text: '500');

  final Set<String> _selectedPreferences = {};

  TripPlan? _optimizedPlan;
  String? _errorMessage;

  bool _isOptimizing = false;

  final List<String> _preferences = [
    'Nature',
    'Food',
    'Culture',
    'History',
    'Adventure',
    'Entertainment',
    'Shopping',
  ];

  void _optimizeTrip() {
    final budget = double.tryParse(_budgetController.text);

    if (budget == null || budget < 0) {
      setState(() {
        _errorMessage = 'Please enter a valid budget.';
        _optimizedPlan = null;
      });
      return;
    }

    if (widget.candidates.isEmpty) {
      setState(() {
        _errorMessage =
            'No activities are available to optimize.';
        _optimizedPlan = null;
      });
      return;
    }

    setState(() {
      _isOptimizing = true;
      _errorMessage = null;
      _optimizedPlan = null;
    });

    try {
      // The optimizer returns a TripPlan synchronously.
      final result = widget.optimizer.optimize(
        candidates: widget.candidates,
        budget: budget,
        preferences: _selectedPreferences.toList(),
      );

      setState(() {
        _optimizedPlan = result;
        _isOptimizing = false;
      });
    } catch (error) {
      setState(() {
        _errorMessage = 'Optimization failed: $error';
        _isOptimizing = false;
      });
    }
  }

  String _formatTime(int minutes) {
    final hour = minutes ~/ 60;
    final minute = minutes % 60;

    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;

    return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
  }

  @override
  void dispose() {
    _budgetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Trip Optimizer'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Build Your Ideal Trip',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Customize your preferences and let the optimizer '
                'create a plan that works for your budget.',
              ),

              const SizedBox(height: 24),

              const Text(
                'Your Budget',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              TextField(
                controller: _budgetController,
                keyboardType:
                    const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  prefixText: '\$ ',
                  hintText: 'Enter your budget',
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 24),

              const Text(
                'What Are You Interested In?',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _preferences.map((preference) {
                  final selected =
                      _selectedPreferences.contains(preference);

                  return FilterChip(
                    label: Text(preference),
                    selected: selected,
                    onSelected: (isSelected) {
                      setState(() {
                        if (isSelected) {
                          _selectedPreferences.add(preference);
                        } else {
                          _selectedPreferences.remove(preference);
                        }
                      });
                    },
                  );
                }).toList(),
              ),

              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed:
                      _isOptimizing ? null : _optimizeTrip,
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('Optimize My Trip'),
                ),
              ),

              if (_isOptimizing) ...[
                const SizedBox(height: 20),
                const Center(
                  child: CircularProgressIndicator(),
                ),
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(8),
                    child: Text('Creating your itinerary...'),
                  ),
                ),
              ],

              if (_errorMessage != null) ...[
                const SizedBox(height: 16),
                Text(
                  _errorMessage!,
                  style: const TextStyle(
                    color: Colors.red,
                  ),
                ),
              ],

              if (_optimizedPlan != null) ...[
                const SizedBox(height: 28),
                _buildPlanResults(_optimizedPlan!),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlanResults(TripPlan plan) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),

        const Text(
          'Your Optimized Itinerary',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 12),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  plan.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                Text(
                  'Total Cost: '
                  '\$${plan.totalCost.toStringAsFixed(2)}',
                ),

                const SizedBox(height: 8),

                Text(
                  'Preference Coverage: '
                  '${(plan.preferenceCoverage * 100).toStringAsFixed(0)}%',
                ),

                const SizedBox(height: 8),

                Text(
                  plan.feasible
                      ? 'Budget Status: Within Budget'
                      : 'Budget Status: Some Activities Excluded',
                  style: TextStyle(
                    color: plan.feasible
                        ? Colors.green
                        : Colors.orange,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 12),

                Text(plan.explanation),

                if (plan.isFallback) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Fallback Plan',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        const Text(
          'Planned Activities',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 8),

        if (plan.activities.isEmpty)
          const Text('No activities were selected.')
        else
          ...plan.activities.map((activity) {
            return Card(
              child: ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.place),
                ),
                title: Text(activity.name),
                subtitle: Text(
                  'Day ${activity.day} • '
                  '${_formatTime(activity.startMinutes)} • '
                  '${activity.durationMinutes} minutes',
                ),
                trailing: Text(
                  '\$${activity.cost.toStringAsFixed(2)}',
                ),
              ),
            );
          }),
      ],
    );
  }
}
