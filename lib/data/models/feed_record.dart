/// Feed given to a batch on one day.
class FeedRecord {
  /// One bag of feed weighs 50 kg (as in your design).
  static const double bagKg = 50;

  static const String starter = 'starter';
  static const String grower = 'grower';
  static const String finisher = 'finisher';

  final int? id;
  final int batchId;
  final DateTime date;
  final String feedType; // starter, grower or finisher
  final double quantityKg;
  final double? cost;
  final String? notes;

  const FeedRecord({
    this.id,
    required this.batchId,
    required this.date,
    required this.feedType,
    required this.quantityKg,
    this.cost,
    this.notes,
  });

  double get bags => quantityKg / bagKg;

  /// Which feed a flock of this age normally gets.
  static String suggestedType(int ageInDays) {
    if (ageInDays <= 10) return starter;
    if (ageInDays <= 24) return grower;
    return finisher;
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'batch_id': batchId,
      'date': date.toIso8601String(),
      'feed_type': feedType,
      'quantity_kg': quantityKg,
      'cost': cost,
      'notes': notes,
    };
  }

  factory FeedRecord.fromMap(Map<String, Object?> map) {
    return FeedRecord(
      id: map['id'] as int?,
      batchId: map['batch_id'] as int,
      date: DateTime.parse(map['date'] as String),
      feedType: map['feed_type'] as String,
      quantityKg: (map['quantity_kg'] as num).toDouble(),
      cost: (map['cost'] as num?)?.toDouble(),
      notes: map['notes'] as String?,
    );
  }
}