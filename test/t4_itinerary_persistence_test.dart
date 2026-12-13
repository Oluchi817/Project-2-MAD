import 'package:flutter_test/flutter_test.dart';
import 'package:tropica_guide/models/itinerary_item.dart';

void main() {
  group('Test T4: Itinerary CRUD, Reorder, Overlap Warning & Persistence', () {
    test('detects overlapping itinerary items and clears warning after reorder/time shift', () {
      const tour = ItineraryItem(
        id: 'item_1',
        dayId: 'day_1',
        title: '09:00 Pastéis Tour',
        startMinutes: 540, // 09:00
        durationMinutes: 90, // ends 10:30 (630)
        cost: 20.0,
        order: 0,
      );

      const tramOverlapping = ItineraryItem(
        id: 'item_2',
        dayId: 'day_1',
        title: '10:00 Tram 28 Ride',
        startMinutes: 600, // 10:00 -> overlaps 09:00-10:30
        durationMinutes: 60,
        cost: 10.0,
        order: 1,
      );

      expect(tour.overlapsWith(tramOverlapping), isTrue);

      const tramReordered = ItineraryItem(
        id: 'item_2',
        dayId: 'day_1',
        title: '10:30 Tram 28 Ride',
        startMinutes: 630,
        durationMinutes: 60,
        cost: 10.0,
        order: 1,
      );

      expect(tour.overlapsWith(tramReordered), isFalse);
    });

    test(
      'round-trips toMap/fromMap cleanly for offline/restart persistence',
      () {
        const original = ItineraryItem(
          id: 'item_99',
          dayId: 'day_2',
          activityId: 'act_belem',
          title: 'Belém Tower',
          startMinutes: 840,
          durationMinutes: 90,
          cost: 12.0,
          order: 2,
          version: 3,
          updatedBy: 'uid_marquez',
        );

        final restored = ItineraryItem.fromMap(original.toMap(), original.id);
        expect(restored.id, 'item_99');
        expect(restored.order, 2);
        expect(restored.version, 3);
        expect(restored.cost, 12.0);
      },
    );
  });
}
