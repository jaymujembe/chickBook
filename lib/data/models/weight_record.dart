/// One weigh-in: some birds were weighed, and we know their combined weight.
class WeightRecord {
  final int? id;
  final int batchId;
  final DateTime date;
  final int birdsWeighed; // the sample size
  final double totalWeightKg; // combined weight of those birds
  final String? notes;

  const WeightRecord({
    this.id,
    required this.batchId,
    required this.date,
    required this.birdsWeighed,
    required this.totalWeightKg,
    this.notes,
  });

  /// The average weight of one bird, in kg.
  double get averageKg =>
      birdsWeighed == 0 ? 0.0 : totalWeightKg / birdsWeighed;

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'batch_id': batchId,
      'date': date.toIso8601String(),
      'birds_weighed': birdsWeighed,
      'total_weight_kg': totalWeightKg,
      'notes': notes,
    };
  }

  factory WeightRecord.fromMap(Map<String, Object?> map) {
    return WeightRecord(
      id: map['id'] as int?,
      batchId: map['batch_id'] as int,
      date: DateTime.parse(map['date'] as String),
      birdsWeighed: map['birds_weighed'] as int,
      totalWeightKg: (map['total_weight_kg'] as num).toDouble(),
      notes: map['notes'] as String?,
    );
  }
}