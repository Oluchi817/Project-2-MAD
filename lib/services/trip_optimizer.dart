
import '../models/tropica_models.dart';

abstract class TripOptimizer {
  TripPlan optimize({
    required List<PlanActivity> candidates,
    required double budget,
    required List<String> preferences,
  });
}

class RuleBasedTripOptimizer implements TripOptimizer {
  @override
  TripPlan optimize({
    required List<PlanActivity> candidates,
    required double budget,
    required List<String> preferences,
  }) {
    if (candidates.isEmpty) {
      return const TripPlan(
        name: 'No itinerary available',
        totalCost: 0,
        preferenceCoverage: 0,
        feasible: false,
        explanation: 'Add some activities before optimizing your trip.',
        activities: [],
        isFallback: true,
      );
    }

    // Sort lower-cost activities first to help stay within budget.
    final sortedCandidates = List<PlanActivity>.from(candidates)
      ..sort((a, b) => a.cost.compareTo(b.cost));

    final selectedActivities = <PlanActivity>[];
    double totalCost = 0;

    for (final activity in sortedCandidates) {
      if (totalCost + activity.cost <= budget) {
        selectedActivities.add(activity);
        totalCost += activity.cost;
      }
    }

    // Restore chronological order.
    selectedActivities.sort((a, b) {
      final dayComparison = a.day.compareTo(b.day);

      if (dayComparison != 0) {
        return dayComparison;
      }

      return a.startMinutes.compareTo(b.startMinutes);
    });

    // Calculate preference coverage using activity names.
    int matchedPreferences = 0;

    for (final preference in preferences) {
      final matches = selectedActivities.any(
        (activity) => activity.name
            .toLowerCase()
            .contains(preference.toLowerCase()),
      );

      if (matches) {
        matchedPreferences++;
      }
    }

    final coverage = preferences.isEmpty
        ? 1.0
        : matchedPreferences / preferences.length;

    final allActivitiesFit =
        selectedActivities.length == candidates.length;

    return TripPlan(
      name: 'Optimized Trip Plan',
      totalCost: totalCost,
      preferenceCoverage: coverage,
      feasible: allActivitiesFit,
      explanation: allActivitiesFit
          ? 'All activities fit within your budget.'
          : 'Some activities were excluded to keep the plan within your budget.',
      activities: selectedActivities,
      isFallback: false,
    );
  }
}
