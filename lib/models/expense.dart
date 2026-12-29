class ExpenseCategories {
  static const String transportasi = 'Transportasi';
  static const String akomodasi = 'Akomodasi';
  static const String konsumsi = 'Konsumsi';
  static const String tiketWisata = 'Tiket & Wisata';
  static const String belanja = 'Belanja';
  static const String lainnya = 'Lainnya';

  static const List<String> all = [
    transportasi,
    akomodasi,
    konsumsi,
    tiketWisata,
    belanja,
    lainnya,
  ];
}

class Expense {
  final int? id;
  final int tripId;
  final String category;
  final String? note;
  final int amount;
  final DateTime createdAt;

  const Expense({
    this.id,
    required this.tripId,
    required this.category,
    this.note,
    required this.amount,
    required this.createdAt,
  });

  Expense copyWith({
    int? id,
    int? tripId,
    String? category,
    String? note,
    bool clearNote = false,
    int? amount,
    DateTime? createdAt,
  }) {
    return Expense(
      id: id ?? this.id,
      tripId: tripId ?? this.tripId,
      category: category ?? this.category,
      note: clearNote ? null : (note ?? this.note),
      amount: amount ?? this.amount,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'trip_id': tripId,
      'category': category,
      'note': note,
      'amount': amount,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'] as int?,
      tripId: (map['trip_id'] as num).toInt(),
      category: map['category'] as String,
      note: map['note'] as String?,
      amount: (map['amount'] as num).toInt(),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
