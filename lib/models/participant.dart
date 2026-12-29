class Participant {
  final int? id;
  final int tripId;
  final String name;

  const Participant({
    this.id,
    required this.tripId,
    required this.name,
  });

  Participant copyWith({
    int? id,
    int? tripId,
    String? name,
  }) {
    return Participant(
      id: id ?? this.id,
      tripId: tripId ?? this.tripId,
      name: name ?? this.name,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'trip_id': tripId,
      'name': name,
    };
  }

  factory Participant.fromMap(Map<String, dynamic> map) {
    return Participant(
      id: map['id'] as int?,
      tripId: (map['trip_id'] as num).toInt(),
      name: map['name'] as String,
    );
  }
}
