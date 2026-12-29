import '../services/trip_calculator.dart';

class Trip {
  final int? id;
  final String destination;
  final DateTime startDate;
  final DateTime endDate;
  final int budget;
  final DateTime createdAt;

  const Trip({
    this.id,
    required this.destination,
    required this.startDate,
    required this.endDate,
    required this.budget,
    required this.createdAt,
  });

  int get totalDays => TripCalculator.calculateTripDays(startDate, endDate);

  Trip copyWith({
    int? id,
    String? destination,
    DateTime? startDate,
    DateTime? endDate,
    int? budget,
    DateTime? createdAt,
  }) {
    return Trip(
      id: id ?? this.id,
      destination: destination ?? this.destination,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      budget: budget ?? this.budget,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'destination': destination,
      'start_date': TripCalculator.formatDateIso(startDate),
      'end_date': TripCalculator.formatDateIso(endDate),
      'budget': budget,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Trip.fromMap(Map<String, dynamic> map) {
    return Trip(
      id: map['id'] as int?,
      destination: map['destination'] as String,
      startDate: TripCalculator.parseDateIso(map['start_date'] as String),
      endDate: TripCalculator.parseDateIso(map['end_date'] as String),
      budget: (map['budget'] as num).toInt(),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
