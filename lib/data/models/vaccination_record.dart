/// Where a vaccination stands today.
enum VaccinationStatus { done, overdue, dueToday, upcoming }

/// One step of a vaccination program: which vaccine, and on which day.
class VaccineStep {
  final String name;
  final int day; // days after the chicks arrive (day 0 = arrival day)

  const VaccineStep(this.name, this.day);

  Map<String, Object> toJson() => {'name': name, 'day': day};

  factory VaccineStep.fromJson(Map<String, dynamic> json) {
    return VaccineStep(json['name'] as String, json['day'] as int);
  }
}

/// The program every new batch starts with, until you change it in More.
class VaccineProgram {
  /// Used when you have not set up your own program.
  static const List<VaccineStep> defaults = [
    VaccineStep('Gumboro', 10),
    VaccineStep('Newcastle', 12),
  ];

  /// The calendar date of a program day, for a batch that arrived on [startDate].
  static DateTime dateFor(DateTime startDate, int day) {
    return DateTime(startDate.year, startDate.month, startDate.day + day);
  }
}

/// One vaccination planned (and later given) for a batch.
class VaccinationRecord {
  final int? id;
  final int batchId;
  final String vaccineName;
  final DateTime scheduledDate;
  final DateTime? givenDate; // null until it has been given
  final String? notes;

  const VaccinationRecord({
    this.id,
    required this.batchId,
    required this.vaccineName,
    required this.scheduledDate,
    this.givenDate,
    this.notes,
  });

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  bool get isDone => givenDate != null;

  /// Days from today until it is due. Negative means it is late.
  int get daysUntilDue =>
      _dateOnly(scheduledDate).difference(_dateOnly(DateTime.now())).inDays;

  VaccinationStatus get status {
    if (isDone) return VaccinationStatus.done;
    final days = daysUntilDue;
    if (days < 0) return VaccinationStatus.overdue;
    if (days == 0) return VaccinationStatus.dueToday;
    return VaccinationStatus.upcoming;
  }

  /// "Today", "Tomorrow", "In 3 days", "2 days overdue"
  String get dueLabel {
    final d = daysUntilDue;
    if (d == 0) return 'Today';
    if (d == 1) return 'Tomorrow';
    if (d > 1) return 'In $d days';
    if (d == -1) return '1 day overdue';
    return '${-d} days overdue';
  }

  VaccinationRecord copyWith({
    String? vaccineName,
    DateTime? scheduledDate,
    DateTime? givenDate,
    bool clearGivenDate = false,
    String? notes,
  }) {
    return VaccinationRecord(
      id: id,
      batchId: batchId,
      vaccineName: vaccineName ?? this.vaccineName,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      givenDate: clearGivenDate ? null : (givenDate ?? this.givenDate),
      notes: notes ?? this.notes,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'batch_id': batchId,
      'vaccine_name': vaccineName,
      'scheduled_date': scheduledDate.toIso8601String(),
      'given_date': givenDate?.toIso8601String(),
      'notes': notes,
    };
  }

  factory VaccinationRecord.fromMap(Map<String, Object?> map) {
    return VaccinationRecord(
      id: map['id'] as int?,
      batchId: map['batch_id'] as int,
      vaccineName: map['vaccine_name'] as String,
      scheduledDate: DateTime.parse(map['scheduled_date'] as String),
      givenDate: map['given_date'] == null
          ? null
          : DateTime.parse(map['given_date'] as String),
      notes: map['notes'] as String?,
    );
  }
}

/// Your vaccines for a batch that is being set up, with dates worked out
/// from the arrival date. Any date can be changed by hand.
class VaccinePlan {
  VaccinePlan(this.startDate, this.steps);

  DateTime startDate;

  /// The program this plan follows (from More → Vaccination program).
  final List<VaccineStep> steps;

  final Map<int, DateTime> _changed = {};

  int get length => steps.length;

  String nameAt(int i) => steps[i].name;

  DateTime dateAt(int i) =>
      _changed[i] ?? VaccineProgram.dateFor(startDate, steps[i].day);

  /// Which day of the batch's life step [i] falls on (day 0 = arrival).
  int dayAt(int i) {
    DateTime d(DateTime x) => DateTime(x.year, x.month, x.day);
    return d(dateAt(i)).difference(d(startDate)).inDays;
  }

  void reschedule(int i, DateTime date) {
    _changed[i] = DateTime(date.year, date.month, date.day);
  }

  /// The arrival date changed, so the dates follow it again.
  void setStartDate(DateTime date) {
    startDate = date;
    _changed.clear();
  }

  List<VaccinationRecord> toRecords(int batchId) {
    return [
      for (var i = 0; i < length; i++)
        VaccinationRecord(
          batchId: batchId,
          vaccineName: nameAt(i),
          scheduledDate: dateAt(i),
        ),
    ];
  }
}