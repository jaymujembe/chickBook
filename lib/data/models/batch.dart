/// One flock of broilers, from the day the chicks arrive until they are sold.
class Batch {
  /// A standard broiler cycle in days (your design uses 42).
  static const int cycleDays = 42;

  final int? id; // null until saved in the database
  final String name; // e.g. "Batch #001"
  final String? house; // e.g. "House 1"
  final String? breed; // e.g. "Ross 308"
  final String? supplier;
  final DateTime startDate;
  final DateTime? endDate;
  final int initialCount;
  final double costPerChick;
  final String status; // 'active' or 'closed'
  final String? notes;
  final DateTime createdAt;

  const Batch({
    this.id,
    required this.name,
    this.house,
    this.breed,
    this.supplier,
    required this.startDate,
    this.endDate,
    required this.initialCount,
    this.costPerChick = 0,
    this.status = 'active',
    this.notes,
    required this.createdAt,
  });

  bool get isActive => status == 'active';

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Day 0 is the day the chicks arrive.
  int get ageInDays {
    final end = _dateOnly(endDate ?? DateTime.now());
    final days = end.difference(_dateOnly(startDate)).inDays;
    return days < 0 ? 0 : days;
  }

  /// 0.0 to 1.0: how far through the 42-day cycle the batch is.
  double get cycleProgress {
    final p = ageInDays / cycleDays;
    return p > 1 ? 1.0 : p;
  }

  int get daysToHarvest {
    final left = cycleDays - ageInDays;
    return left < 0 ? 0 : left;
  }

  /// What the chicks cost in total.
  double get chickCost => initialCount * costPerChick;

   Batch copyWith({
    int? id,
    String? name,
    String? house,
    String? breed,
    String? supplier,
    DateTime? startDate,
    DateTime? endDate,
    bool clearEndDate = false,
    int? initialCount,
    double? costPerChick,
    String? status,
    String? notes,
  }) {
    return Batch(
      id: id ?? this.id,
      name: name ?? this.name,
      house: house ?? this.house,
      breed: breed ?? this.breed,
      supplier: supplier ?? this.supplier,
      startDate: startDate ?? this.startDate,
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      initialCount: initialCount ?? this.initialCount,
      costPerChick: costPerChick ?? this.costPerChick,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      createdAt: createdAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'house': house,
      'breed': breed,
      'supplier': supplier,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate?.toIso8601String(),
      'initial_count': initialCount,
      'cost_per_chick': costPerChick,
      'status': status,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Batch.fromMap(Map<String, Object?> map) {
    return Batch(
      id: map['id'] as int?,
      name: map['name'] as String,
      house: map['house'] as String?,
      breed: map['breed'] as String?,
      supplier: map['supplier'] as String?,
      startDate: DateTime.parse(map['start_date'] as String),
      endDate: map['end_date'] == null
          ? null
          : DateTime.parse(map['end_date'] as String),
      initialCount: map['initial_count'] as int,
      costPerChick: (map['cost_per_chick'] as num).toDouble(),
      status: map['status'] as String,
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}