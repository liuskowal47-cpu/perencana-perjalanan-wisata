import '../services/trip_calculator.dart';

class Activity {
  final int? id;
  final int tripId;
  final String title;
  final DateTime date;
  final String startTime;
  final String endTime;
  final String? location;
  final double? latitude;
  final double? longitude;

  const Activity({
    this.id,
    required this.tripId,
    required this.title,
    required this.date,
    required this.startTime,
    required this.endTime,
    this.location,
    this.latitude,
    this.longitude,
  });

  bool get hasCoordinates => latitude != null && longitude != null;

  Activity copyWith({
    int? id,
    int? tripId,
    String? title,
    DateTime? date,
    String? startTime,
    String? endTime,
    String? location,
    bool clearLocation = false,
    double? latitude,
    double? longitude,
    bool clearCoordinates = false,
  }) {
    return Activity(
      id: id ?? this.id,
      tripId: tripId ?? this.tripId,
      title: title ?? this.title,
      date: date ?? this.date,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      location: clearLocation ? null : (location ?? this.location),
      latitude: clearCoordinates ? null : (latitude ?? this.latitude),
      longitude: clearCoordinates ? null : (longitude ?? this.longitude),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'trip_id': tripId,
      'title': title,
      'date': TripCalculator.formatDateIso(date),
      'start_time': startTime,
      'end_time': endTime,
      'location': location,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  factory Activity.fromMap(Map<String, dynamic> map) {
    return Activity(
      id: map['id'] as int?,
      tripId: (map['trip_id'] as num).toInt(),
      title: map['title'] as String,
      date: TripCalculator.parseDateIso(map['date'] as String),
      startTime: map['start_time'] as String,
      endTime: map['end_time'] as String,
      location: map['location'] as String?,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
    );
  }
}
