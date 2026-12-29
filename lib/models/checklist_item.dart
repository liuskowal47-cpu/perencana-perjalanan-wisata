class ChecklistItem {
  final int? id;
  final int tripId;
  final String itemName;
  final bool isChecked;

  const ChecklistItem({
    this.id,
    required this.tripId,
    required this.itemName,
    this.isChecked = false,
  });

  ChecklistItem copyWith({
    int? id,
    int? tripId,
    String? itemName,
    bool? isChecked,
  }) {
    return ChecklistItem(
      id: id ?? this.id,
      tripId: tripId ?? this.tripId,
      itemName: itemName ?? this.itemName,
      isChecked: isChecked ?? this.isChecked,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'trip_id': tripId,
      'item_name': itemName,
      'is_checked': isChecked ? 1 : 0,
    };
  }

  factory ChecklistItem.fromMap(Map<String, dynamic> map) {
    return ChecklistItem(
      id: map['id'] as int?,
      tripId: (map['trip_id'] as num).toInt(),
      itemName: map['item_name'] as String,
      isChecked: (map['is_checked'] as int? ?? 0) == 1,
    );
  }
}
