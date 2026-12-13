import 'package:flutter/material.dart';

import '../models/ai_suggestion_model.dart';
import '../models/itinerary_item.dart';
import '../services/ai_baseline_planner.dart';
import '../services/gemini_ai_service.dart';
import '../services/telemetry_service.dart';

class S5AiOptimizerScreen extends StatefulWidget {
  final String tripId;
  final List<ItineraryItem> currentItems;
  final Set<String> closedActivityIds;
  final double maxBudget;
  final bool hasStormAlert;

  const S5AiOptimizerScreen({
    super.key,
    required this.tripId,
    required this.currentItems,
    this.closedActivityIds = const {},
    required this.maxBudget,
    this.hasStormAlert = false,
  });

  @override
  State<S5AiOptimizerScreen> createState() => _S5AiOptimizerScreenState();
}

class _S5AiOptimizerScreenState extends State<S5AiOptimizerScreen> {
  final _gemini = GeminiAiService();
  final _baseline = AiBaselinePlanner();
  final _telemetry = TelemetryService();

  static String _persistedGoal = 'cheapest';
  static bool _persistedSimulateFailure = false;
  String _goal = _persistedGoal;
  bool _loading = false;
  bool _simulateFailure = _persistedSimulateFailure; // Demo toggle for Test T7
  List<AiSuggestionPlan> _plans = [];

  Future<void> _runOptimizer() async {
    setState(() => _loading = true);
    try {
      if (_simulateFailure) {
        throw Exception('Simulated Gemini timeout / invalid closed venue');
      }
      final aiPlans = await _gemini.generatePlans(
        items: widget.currentItems,
        maxBudget: widget.maxBudget,
        weatherSummary: widget.hasStormAlert ? 'Storm alert' : 'Clear',
        goal: _goal,
      );

      // Guard against AI suggesting a closed activity (Test T7 validation)
      final validAiPlans = aiPlans.where((p) {
        final selected = widget.currentItems.where(
          (item) => p.itemIds.contains(item.id),
        );
        return !selected.any(
          (item) =>
              item.activityId != null &&
              widget.closedActivityIds.contains(item.activityId),
        );
      }).toList();

      if (validAiPlans.isEmpty) {
        throw Exception('AI suggested closed venue — triggering fallback');
      }

      setState(() {
        _plans = validAiPlans;
        _loading = false;
      });
    } catch (_) {
      // Automatic privacy-safe fallback to Marquez's deterministic rule-based planner
      final safePlan = _baseline.generateBaselinePlan(
        items: widget.currentItems,
        closedActivityIds: widget.closedActivityIds,
        maxBudget: widget.maxBudget,
        hasStormAlert: widget.hasStormAlert,
        planId: 'plan_fallback',
        label: 'Rule-Based Fallback Plan (Safe)',
      );
      setState(() {
        _plans = [safePlan];
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final baselineCost = widget.currentItems.fold<double>(
      0,
      (s, i) => s + i.cost,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('AI Trip Optimizer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'cheapest', label: Text('Cheapest')),
              ButtonSegment(value: 'coverage', label: Text('Most Coverage')),
            ],
            selected: {_goal},
            onSelectionChanged: (v) => setState(() {
              _goal = v.first;
              _persistedGoal = v.first;
            }),
          ),
          SwitchListTile(
            title: const Text('Simulate AI Failure / Closed Venue (Test T7)'),
            value: _simulateFailure,
            onChanged: (v) => setState(() {
              _simulateFailure = v;
              _persistedSimulateFailure = v;
            }),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.auto_awesome),
            label: Text(
              _loading ? 'Optimizing...' : 'Generate Optimized Plans',
            ),
            onPressed: _loading ? null : _runOptimizer,
          ),
          const SizedBox(height: 16),
          ..._plans.map((plan) {
            final costDelta = plan.totalCost - baselineCost;
            return Card(
              color: plan.isFallbackRuleBased ? Colors.amber.shade50 : null,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            plan.label,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        if (plan.isFallbackRuleBased)
                          const Chip(label: Text('Rule-Based Fallback')),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Total: \$${plan.totalCost.toStringAsFixed(0)} '
                      '(${costDelta >= 0 ? "+" : ""}\$${costDelta.toStringAsFixed(0)} vs current) • '
                      '${plan.activityCount} activities',
                    ),
                    const SizedBox(height: 6),
                    Text(plan.rationale),
                    if (plan.packingAdditions.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'Packing additions: ${plan.packingAdditions.join(", ")}',
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton(
                        onPressed: () async {
                          await _telemetry.logAiPlanAccepted(
                            widget.tripId,
                            plan.id,
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Applied ${plan.label} to trip!'),
                              ),
                            );
                          }
                        },
                        child: const Text('Accept Plan'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
