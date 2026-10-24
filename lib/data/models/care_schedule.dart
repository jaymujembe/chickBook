import 'batch.dart';
import 'vaccination_record.dart';

/// What kind of job it is. Used for the icon and colour.
enum CareKind { arrival, vitamin, vaccine, feed, weigh, booster, water }

/// One job to do on one day.
class CareTask {
  final CareKind kind;
  final String title;
  final String? detail;

  /// True for a vaccine that has already been marked as given.
  final bool done;

  const CareTask(this.kind, this.title, {this.detail, this.done = false});
}

/// A batch and the jobs to do for it on one day.
class TodaySection {
  final Batch batch;
  final int day;
  final List<CareTask> tasks;

  const TodaySection(this.batch, this.day, this.tasks);
}

/// The daily plan from the "Uyoya Broilers" guide (General Broilers
/// Programme, days 1 to 42, plus its arrival-day steps and feeding programme).
/// Vaccines come from each batch's own vaccination schedule.
class CareSchedule {
  CareSchedule._();

  /// The plan covers days 0 to 42 (day 0 is the day the chicks arrive).
  static const int lastDay = 42;

  /// The guide's expected bird weight in grams at the end of each week.
  static const Map<int, int> expectedWeightG = {
    7: 185,
    14: 465,
    21: 943,
    28: 1524,
    35: 2191,
    42: 2857,
  };

  static const String _vaccineHint =
      'Thirst the birds for 1-2 hours first (no water). Mix the vaccine in '
      'boiled water that has cooled to room temperature and let them drink '
      'it within 2 hours. Confirm the vaccine and dose with your supplier '
      'or vet.';

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Which day of the batch's life [date] is (day 0 = arrival day).
  static int dayOf(Batch batch, DateTime date) =>
      _day(date).difference(_day(batch.startDate)).inDays;

  /// The calendar date of day [day] of [batch].
  static DateTime dateOf(Batch batch, int day) {
    final s = batch.startDate;
    return DateTime(s.year, s.month, s.day + day);
  }

  static String _grams(int g) {
    final s = g.toString();
    return g >= 1000
        ? '${s.substring(0, s.length - 3)},${s.substring(s.length - 3)}'
        : s;
  }

  /// For each batch that has jobs on [date], what they are.
  static List<TodaySection> sectionsFor({
    required List<Batch> batches,
    required List<VaccinationRecord> vaccinations,
    required DateTime date,
  }) {
    final sections = <TodaySection>[];
    for (final b in batches) {
      final mine = vaccinations.where((v) => v.batchId == b.id).toList();
      final tasks = tasksOn(batch: b, date: date, vaccinations: mine);
      if (tasks.isNotEmpty) {
        sections.add(TodaySection(b, dayOf(b, date), tasks));
      }
    }
    return sections;
  }

  /// The jobs for [batch] on [date]. Empty before arrival or after day 42.
  static List<CareTask> tasksOn({
    required Batch batch,
    required DateTime date,
    required List<VaccinationRecord> vaccinations,
  }) {
    final day = dayOf(batch, date);
    if (day < 0 || day > lastDay) return const [];

    final today = _day(date);
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final vaccinesToday =
        vaccinations.where((v) => _day(v.scheduledDate) == today).toList();
    final vaccinatedYesterday =
        vaccinations.any((v) => _day(v.scheduledDate) == yesterday);

    final tasks = <CareTask>[];

    // Arrival day
    if (day == 0) {
      tasks.addAll(const [
        CareTask(
          CareKind.arrival,
          'Give StressPack in clean drinking water',
          detail: 'Keep it in the water through the day of arrival, to ease '
              'the stress of the journey.',
        ),
        CareTask(CareKind.feed, 'Give starter feed straight away'),
        CareTask(
          CareKind.water,
          'After 8 hours, switch to chick formula or plain water',
        ),
      ]);
    }

    // Vaccines from the batch's own schedule
    for (final v in vaccinesToday) {
      tasks.add(
        CareTask(
          CareKind.vaccine,
          'Give ${v.vaccineName} vaccine',
          detail: _vaccineHint,
          done: v.isDone,
        ),
      );
    }

    // Vitamins, booster or plain water, from the guide's table
    if (day >= 1) {
      tasks.add(
        _dailyMedicine(
          day,
          vaccineToday: vaccinesToday.isNotEmpty,
          afterVaccine: vaccinatedYesterday,
        ),
      );
    }

    // Feed changes (starter to day 14, grower to day 28, then finisher)
    if (day == 15) {
      tasks.add(
        const CareTask(
          CareKind.feed,
          'Switch from starter to grower feed',
          detail: 'Change gradually: add the new feed on top of the old so '
              'the two mix.',
        ),
      );
    }
    if (day == 29) {
      tasks.add(
        const CareTask(
          CareKind.feed,
          'Switch from grower to finisher feed',
          detail: 'Change gradually: add the new feed on top of the old so '
              'the two mix.',
        ),
      );
    }

    // Weigh-in days
    final expected = expectedWeightG[day];
    if (expected != null) {
      tasks.add(
        CareTask(
          CareKind.weigh,
          'Weigh a sample of birds',
          detail: 'The guide expects about ${_grams(expected)} g at day '
              '$day. Record it with + then Record weight.',
        ),
      );
    }

    return tasks;
  }

  /// The daily vitamins, booster or plain water for [day], as in the guide.
  static CareTask _dailyMedicine(
    int day, {
    required bool vaccineToday,
    required bool afterVaccine,
  }) {
    // The guide: StressPack with each vaccine, and again the day after.
    if (vaccineToday) {
      return const CareTask(
        CareKind.vitamin,
        'Give StressPack with the vaccine',
      );
    }
    if (afterVaccine) {
      return const CareTask(
        CareKind.vitamin,
        'Give StressPack (the day after a vaccination)',
      );
    }
    if (day == 1) {
      return const CareTask(
        CareKind.vitamin,
        'Give StressPack or sugar solution in the drinking water',
      );
    }
    if (day <= 5 || day == 9) {
      return const CareTask(
        CareKind.vitamin,
        'Give StressPack in the drinking water',
      );
    }
    if (day <= 21) {
      return const CareTask(
        CareKind.vitamin,
        'Give Vitamin E in the drinking water',
      );
    }
    if (day == 22) {
      return const CareTask(CareKind.water, 'Give plain clean water only');
    }
    if (day <= 33) {
      return const CareTask(
        CareKind.booster,
        'Give a broiler booster in the drinking water',
        detail: 'Examples from the guide: ANUPC Broiler Boost Multivitamin, '
            'Nadis Broiler Booster, Fisbroil Broiler Booster Super Tonic.',
      );
    }
    return const CareTask(CareKind.water, 'Give plain clean water only');
  }
}