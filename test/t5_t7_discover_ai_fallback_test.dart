import 'package:flutter_test/flutter_test.dart';
import 'package:tropica_guide/models/activity_model.dart';
import 'package:tropica_guide/models/itinerary_item.dart';
import 'package:tropica_guide/services/ai_baseline_planner.dart';

void main() {
  group('Tests T5 & T7: Discover States & AI Failure Fallback', () {
    test(
      'Test T5: distinguishes stale, closed, and open/empty activity states',
      () {
        final freshOpen = Activity(
          id: 'a1',
          name: 'Pastéis Tasting',
          category: 'food',
          status: 'open',
          cost: 12,
          cachedAt: DateTime.now(),
        );
        final staleOpen = Activity(
          id: 'a2',
          name: 'Old Monastery Cache',
          category: 'culture',
          status: 'open',
          cost: 18,
          cachedAt: DateTime.now().subtract(const Duration(hours: 30)),
        );
        final closedVenue = Activity(
          id: 'a3',
          name: 'Storm-Closed Trail',
          category: 'outdoors',
          status: 'closed',
          cost: 0,
          cachedAt: DateTime.now(),
        );

        expect(freshOpen.isStale, isFalse);
        expect(staleOpen.isStale, isTrue);
        expect(closedVenue.status, 'closed');

        final all = [freshOpen, staleOpen, closedVenue];
        final noMatchFilter = all
            .where((a) => a.category == 'transit')
            .toList();
        expect(noMatchFilter, isEmpty);
      },
    );

    test('Test T7: fallback planner drops closed venues and labels rule-based plan', () {
      final planner = AiBaselinePlanner();
      final fallback = planner.generateBaselinePlan(
        items: const [
          ItineraryItem(
            id: 'i1',
            dayId: 'day_1',
            activityId: 'a1',
            title: 'Pastéis Tasting',
            startMinutes: 540,
            durationMinutes: 60,
            cost: 12,
            order: 0,
          ),
          ItineraryItem(
            id: 'i2',
            dayId: 'day_1',
            activityId: 'a3',
            title: 'Storm-Closed Trail',
            startMinutes: 660,
            durationMinutes: 90,
            cost: 0,
            order: 1,
          ),
        ],
        closedActivityIds: {'a3'},
        maxBudget: 100,
        hasStormAlert: true,
        planId: 'plan_fallback',
        label: 'Rule-Based Fallback Plan (Safe)',
      );

      expect(fallback.isFallbackRuleBased, isTrue);
      expect(fallback.itemIds, contains('i1'));
      expect(fallback.itemIds, isNot(contains('i2')));
      expect(fallback.packingAdditions, isNotEmpty);
    });
  });
}
