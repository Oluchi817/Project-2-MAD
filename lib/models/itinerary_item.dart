class ItineraryItem {
  final String id;
  final String dayId;
  final String? activityId;
  final String title;
  final int startMinutes; // minutes from midnight (e.g., 540 = 09:00)
  final int durationMinutes;
  final double cost;
  final int order;
  final int version;
  final String? updatedBy;

  const ItineraryItem({
    required this.id,
    required this.dayId,
    this.activityId,
    required this.title,
    required this.startMinutes,
    required this.durationMinutes,
    this.cost = 0.0,
    required this.order,
    this.version = 1,
    this.updatedBy,
  });

  int get endMinutes => startMinutes + durationMinutes;

  bool overlapsWith(ItineraryItem other) =>
      startMinutes < other.endMinutes && other.startMinutes < endMinutes;

  Map<String, dynamic> toMap() => {
        'dayId': dayId,
        'activityId': activityId,
        'title': title,
        'startMinutes': startMinutes,
        'durationMinutes': durationMinutes,
        'cost': cost,
        'order': order,
        'version': version,
        'updatedBy': updatedBy,
      };

  factory ItineraryItem.fromMap(Map<String, dynamic> map, String id) =>
      ItineraryItem(
        id: id,
        dayId: map['dayId'] ?? '',
        activityId: map['activityId'],
        title: map['title'] ?? '',
        startMinutes: (map['startMinutes'] ?? 540) as int,
        durationMinutes: (map['durationMinutes'] ?? 60) as int,
        cost: (map['cost'] ?? 0).toDouble(),
        order: (map['order'] ?? 0) as int,
        version: (map['version'] ?? 1) as int,
        updatedBy: map['updatedBy'],
      );
}