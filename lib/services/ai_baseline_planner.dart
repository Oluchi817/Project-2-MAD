import '../models/ai_suggestion_model.dart';
import '../models/itinerary_item.dart';

class AiBaselinePlanner {
  /// Pure Dart rule-based baseline:
  /// 1. Drop closed venues
  /// 2. Sort by startMinutes ascending
  /// 3. Resolve time overlaps by dropping colliding lower-order items
  /// 4. Trim most expensive items until totalCost <= maxBudget
  /// 5. Add weather-appropriate packing items
  AiSuggestionPlan generateBaselinePlan({
    required List<ItineraryItem> items,
    required Set<String> closedActivityIds,
    required double maxBudget,
    required bool hasStormAlert,
    String planId = 'plan_baseline',
    String label = 'Rule-Based Safe Plan',
  }) {
    // 1. Filter out closed venues
    final openItems = items
        .where(
          (i) =>
              i.activityId == null || !closedActivityIds.contains(i.activityId),
        )
        .toList();

    // 2. Sort chronologically
    openItems.sort((a, b) => a.startMinutes.compareTo(b.startMinutes));

    // 3. Remove time overlaps
    final nonOverlapping = <ItineraryItem>[];
    for (final candidate in openItems) {
      final collides = nonOverlapping.any(
        (kept) => kept.overlapsWith(candidate),
      );
      if (!collides) {
        nonOverlapping.add(candidate);
      }
    }

    // 4. Trim over-budget items (drop highest cost first while preserving order)
    final budgeted = List<ItineraryItem>.from(nonOverlapping);
    double totalCost = budgeted.fold(0.0, (sum, i) => sum + i.cost);
    while (totalCost > maxBudget && budgeted.isNotEmpty) {
      budgeted.sort((a, b) => b.cost.compareTo(a.cost));
      final removed = budgeted.removeAt(0);
      totalCost -= removed.cost;
    }
    budgeted.sort((a, b) => a.startMinutes.compareTo(b.startMinutes));

    // 5. Weather packing rules
    final packing = <String>[
      if (hasStormAlert) 'Waterproof rain jacket',
      if (hasStormAlert) 'Compact travel umbrella',
      if (!hasStormAlert) 'Sunscreen & sunglasses',
    ];

    return AiSuggestionPlan(
      id: planId,
      label: label,
      itemIds: budgeted.map((i) => i.id).toList(),
      packingAdditions: packing,
      totalCost: totalCost,
      activityCount: budgeted.length,
      rationale: hasStormAlert
          ? 'Sorted schedule, removed overlaps/closed venues, kept within \$${maxBudget.toStringAsFixed(0)}, and added storm gear.'
          : 'Sorted schedule, removed overlaps/closed venues, and kept total cost within \$${maxBudget.toStringAsFixed(0)}.',
      isFallbackRuleBased: true,
    );
  }
}
