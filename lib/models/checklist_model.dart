class Checklist {
  final String id;
  final String title;
  final String? assignedToUid;

  const Checklist({
    required this.id,
    required this.title,
    this.assignedToUid,
  });

  Map<String, dynamic> toMap() => {
        'title': title,
        'assignedToUid': assignedToUid,
      };

  factory Checklist.fromMap(Map<String, dynamic> map, String id) => Checklist(
        id: id,
        title: map['title'] ?? '',
        assignedToUid: map['assignedToUid'],
      );
}

class PackingItem {
  final String id;
  final String label;
  final bool isChecked;
  final String? checkedByUid;
  final int checkCount; // guards idempotency (T2)

  const PackingItem({
    required this.id,
    required this.label,
    this.isChecked = false,
    this.checkedByUid,
    this.checkCount = 0,
  });

  Map<String, dynamic> toMap() => {
        'label': label,
        'isChecked': isChecked,
        'checkedByUid': checkedByUid,
        'checkCount': checkCount,
      };

  factory PackingItem.fromMap(Map<String, dynamic> map, String id) =>
      PackingItem(
        id: id,
        label: map['label'] ?? '',
        isChecked: map['isChecked'] ?? false,
        checkedByUid: map['checkedByUid'],
        checkCount: (map['checkCount'] ?? 0) as int,
      );
}
