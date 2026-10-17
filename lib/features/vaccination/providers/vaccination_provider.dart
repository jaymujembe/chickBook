import 'package:flutter/foundation.dart';
import '../../../data/models/vaccination_record.dart';
import '../../../data/repositories/vaccination_repository.dart';

class VaccinationProvider extends ChangeNotifier {
  VaccinationProvider({VaccinationRepository? repository})
      : _repo = repository ?? VaccinationRepository() {
    load();
  }

  final VaccinationRepository _repo;

  List<VaccinationRecord> _all = [];
  bool _loading = true;

  List<VaccinationRecord> get all => _all;
  bool get loading => _loading;

  /// One batch's vaccinations, soonest first.
  List<VaccinationRecord> forBatch(int batchId) =>
      _all.where((v) => v.batchId == batchId).toList();

  /// Vaccinations that are due today or late and not given yet,
  /// for the batches in [activeBatchIds].
  List<VaccinationRecord> dueTasks(Set<int> activeBatchIds) {
    return _all.where((v) {
      if (!activeBatchIds.contains(v.batchId)) return false;
      return v.status == VaccinationStatus.dueToday ||
          v.status == VaccinationStatus.overdue;
    }).toList();
  }

  Future<void> load() async {
    _all = await _repo.getAll();
    _loading = false;
    notifyListeners();
  }

  /// Gives a batch your usual program (Gumboro day 10, Newcastle day 12).
  Future<void> scheduleProgram({
    required int batchId,
    required DateTime startDate,
  }) async {
    final records = [
      for (final step in VaccineProgram.defaults)
        VaccinationRecord(
          batchId: batchId,
          vaccineName: step.name,
          scheduledDate: VaccineProgram.dateFor(startDate, step.day),
        ),
    ];
    await _repo.addAll(records);
    await load();
  }

  Future<void> add(VaccinationRecord record) async {
    await _repo.add(record);
    await load();
  }

  Future<void> update(VaccinationRecord record) async {
    await _repo.update(record);
    await load();
  }

  /// Marks it as given today.
  Future<void> markDone(VaccinationRecord record) =>
      update(record.copyWith(givenDate: DateTime.now()));

  /// Undoes "given", for example if it was tapped by mistake.
  Future<void> markPending(VaccinationRecord record) =>
      update(record.copyWith(clearGivenDate: true));

  Future<void> delete(VaccinationRecord record) async {
    await _repo.delete(record.id!);
    await load();
  }
}