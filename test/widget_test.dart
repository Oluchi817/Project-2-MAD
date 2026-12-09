import 'package:flutter_test/flutter_test.dart';
import 'package:tropica_guide/models/trip_models.dart';

void main() {
  test('Trip and ItineraryItem model serialization check', () {
    const item = ItineraryItem(
      id: 'item_1',
      title: 'Old San Juan Walk',
      startMinutes: 540,
      durationMinutes: 90,
      cost: 25.0,
      order: 100,
    );
    expect(item.endMinutes, 630);
    expect(item.toMap()['order'], 100);
  });
}
