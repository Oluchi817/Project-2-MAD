class AiSuggestionPlan {
  final String id; // 'plan_a', 'plan_b', 'plan_c'
  final String label; // 'Plan A: Cheapest', 'Plan B: Most Coverage', etc.
  final List<String> itemIds;
  final List<String> packingAdditions;
  final double totalCost;
  final int activityCount;
  final String rationale;
  final bool isFallbackRuleBased;

  const AiSuggestionPlan({
    required this.id,
    required this.label,
    required this.itemIds,
    this.packingAdditions = const [],
    required this.totalCost,
    required this.activityCount,
    required this.rationale,
    this.isFallbackRuleBased = false,
  });

  Map<String, dynamic> toMap() => {
        'label': label,
        'itemIds': itemIds,
        'packingAdditions': packingAdditions,
        'totalCost': totalCost,
        'activityCount': activityCount,
        'rationale': rationale,
        'isFallbackRuleBased': isFallbackRuleBased,
      };

  factory AiSuggestionPlan.fromMap(Map<String, dynamic> map, String id) =>
      AiSuggestionPlan(
        id: id,
        label: map['label'] ?? '',
        itemIds: List<String>.from(map['itemIds'] ?? []),
        packingAdditions: List<String>.from(map['packingAdditions'] ?? []),
        totalCost: (map['totalCost'] ?? 0).toDouble(),
        activityCount: (map['activityCount'] ?? 0) as int,
        rationale: map['rationale'] ?? '',
        isFallbackRuleBased: map['isFallbackRuleBased'] ?? false,
      );
}
