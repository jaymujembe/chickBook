/// Birds lost on one day: found dead, or culled on purpose.
class MortalityRecord {
  static const String death = 'death';
  static const String cull = 'cull';

  final int? id;
  final int batchId;
  final DateTime date;
  final int count;
  final String kind; // 'death' or 'cull'
  final String? cause;
  final String? notes;

  const MortalityRecord({
    this.id,
    required this.batchId,
    required this.date,
    required this.count,
    this.kind = death,
    this.cause,
    this.notes,
  });

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'batch_id': batchId,
      'date': date.toIso8601String(),
      'count': count,
      'kind': kind,
      'cause': cause,
      'notes': notes,
    };
  }

  factory MortalityRecord.fromMap(Map<String, Object?> map) {
    return MortalityRecord(
      id: map['id'] as int?,
      batchId: map['batch_id'] as int,
      date: DateTime.parse(map['date'] as String),
      count: map['count'] as int,
      kind: map['kind'] as String,
      cause: map['cause'] as String?,
      notes: map['notes'] as String?,
    );
  }
}