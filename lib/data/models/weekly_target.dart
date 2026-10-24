/// What you aim for by the end of a week: average bird weight and FCR.
/// Either one can be left empty.
class WeeklyTarget {
  final double? weightG; // average weight of one bird, in grams
  final double? fcr; // feed conversion ratio

  const WeeklyTarget({this.weightG, this.fcr});

  bool get isEmpty => weightG == null && fcr == null;

  Map<String, Object?> toJson() => {'weightG': weightG, 'fcr': fcr};

  factory WeeklyTarget.fromJson(Map<String, dynamic> json) {
    return WeeklyTarget(
      weightG: (json['weightG'] as num?)?.toDouble(),
      fcr: (json['fcr'] as num?)?.toDouble(),
    );
  }
}

class TargetProgram {
  /// The weeks we compare (week 1 = days 1 to 7 after the chicks arrive).
  static const int weeks = 6;

  /// No targets set yet.
  static const List<WeeklyTarget> none = [
    WeeklyTarget(),
    WeeklyTarget(),
    WeeklyTarget(),
    WeeklyTarget(),
    WeeklyTarget(),
    WeeklyTarget(),
  ];

  /// Ross 308 / 308 FF "as-hatched" objectives from Aviagen's 2022 booklet,
  /// at the end of weeks 1 to 6 (days 7, 14, 21, 28, 35 and 42). Rounded.
  /// Only a starting point: use the guide for your own breed.
  static const List<WeeklyTarget> ross308 = [
    WeeklyTarget(weightG: 213, fcr: 0.78),
    WeeklyTarget(weightG: 533, fcr: 1.01),
    WeeklyTarget(weightG: 1012, fcr: 1.14),
    WeeklyTarget(weightG: 1616, fcr: 1.27),
    WeeklyTarget(weightG: 2296, fcr: 1.40),
    WeeklyTarget(weightG: 2998, fcr: 1.53),
  ];
}