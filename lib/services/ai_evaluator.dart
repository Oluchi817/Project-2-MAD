import '../models/ai_suggestion_model.dart';
import '../models/itinerary_item.dart';
import 'ai_baseline_planner.dart';

class SyntheticTripFixture {
  final String name;
  final List<ItineraryItem> items;
  final Set<String> closedActivityIds;
  final double maxBudget;
  final bool hasStormAlert;

  const SyntheticTripFixture({
    required this.name,
    required this.items,
    this.closedActivityIds = const {},
    required this.maxBudget,
    this.hasStormAlert = false,
  });
}

class EvaluationSummary {
  final int totalTrips;
  final int feasiblePlans;
  final double feasiblePlanRate;
  final double avgCost;
  final double avgCoverage;

  const EvaluationSummary({
    required this.totalTrips,
    required this.feasiblePlans,
    required this.feasiblePlanRate,
    required this.avgCost,
    required this.avgCoverage,
  });
}

class AiEvaluator {
  static List<SyntheticTripFixture> buildTenSyntheticTrips() {
    return List.generate(10, (idx) {
      final hasOverlap = idx % 2 == 0;
      final hasStorm = idx % 3 == 0;
      final tightBudget = idx == 4 || idx == 8;

      return SyntheticTripFixture(
        name: 'Synthetic Trip #${idx + 1}',
        maxBudget: tightBudget ? 45.0 : 180.0,
        hasStormAlert: hasStorm,
        closedActivityIds: idx % 4 == 0 ? {'act_closed'} : {},
        items: [
          ItineraryItem(
            id: 'i1_$idx',
            dayId: 'day_1',
            activityId: 'act_open_1',
            title: 'Morning Walking Tour',
            startMinutes: 540,
            durationMinutes: 90,
            cost: 25.0,
            order: 0,
          ),
          ItineraryItem(
            id: 'i2_$idx',
            dayId: 'day_1',
            activityId: 'act_open_2',
            title: 'Tram Ride',
            startMinutes: hasOverlap ? 600 : 660, // overlaps i1 when hasOverlap
            durationMinutes: 60,
            cost: 15.0,
            order: 1,
          ),
          ItineraryItem(
            id: 'i3_$idx',
            dayId: 'day_1',
            activityId: 'act_closed',
            title: 'Closed Museum Exhibit',
            startMinutes: 780,
            durationMinutes: 90,
            cost: 30.0,
            order: 2,
          ),
          ItineraryItem(
            id: 'i4_$idx',
            dayId: 'day_1',
            activityId: 'act_open_3',
            title: 'Harbor Sunset Cruise',
            startMinutes: 960,
            durationMinutes: 120,
            cost: 65.0,
            order: 3,
          ),
        ],
      );
    });
  }

  /// Checks 3 feasibility constraints: no overlaps, no closed venues, within budget
  static bool isPlanFeasible(
    AiSuggestionPlan plan,
    SyntheticTripFixture fixture,
  ) {
    if (plan.totalCost > fixture.maxBudget + 0.001) return false;

    final chosen = fixture.items
        .where((item) => plan.itemIds.contains(item.id))
        .toList();

    for (final item in chosen) {
      if (item.activityId != null &&
          fixture.closedActivityIds.contains(item.activityId)) {
        return false;
      }
    }

    for (int i = 0; i < chosen.length; i++) {
      for (int j = i + 1; j < chosen.length; j++) {
        if (chosen[i].overlapsWith(chosen[j])) return false;
      }
    }
    return true;
  }

  static EvaluationSummary evaluateBaselineAcrossFixtures() {
    final fixtures = buildTenSyntheticTrips();
    final planner = AiBaselinePlanner();
    int feasible = 0;
    double totalCost = 0;
    int totalItems = 0;

    for (final f in fixtures) {
      final plan = planner.generateBaselinePlan(
        items: f.items,
        closedActivityIds: f.closedActivityIds,
        maxBudget: f.maxBudget,
        hasStormAlert: f.hasStormAlert,
      );
      if (isPlanFeasible(plan, f)) feasible++;
      totalCost += plan.totalCost;
      totalItems += plan.activityCount;
    }

    return EvaluationSummary(
      totalTrips: fixtures.length,
      feasiblePlans: feasible,
      feasiblePlanRate: feasible / fixtures.length,
      avgCost: totalCost / fixtures.length,
      avgCoverage: totalItems / fixtures.length,
    );
  }
}
