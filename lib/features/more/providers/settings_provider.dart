import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../data/models/vaccination_record.dart';
import '../../../data/models/weekly_target.dart';
import '../../../data/repositories/settings_repository.dart';

class SettingsProvider extends ChangeNotifier {
  SettingsProvider({SettingsRepository? repository})
      : _repo = repository ?? SettingsRepository() {
    load();
  }

  static const _expectedPriceKey = 'expected_price_per_bird';
  static const _userNameKey = 'user_name';
  static const _farmNameKey = 'farm_name';
  static const _lastBackupKey = 'last_backup';
  static const _programKey = 'vaccine_program';
  static const _targetsKey = 'weekly_targets';

  final SettingsRepository _repo;

  double? _expectedPrice;
  String? _userName;
  String? _farmName;
  DateTime? _lastBackup;
  List<VaccineStep>? _program; // null means "use the default program"
  List<WeeklyTarget>? _targets; // null means "no targets set"

  /// The price per bird you expect to sell at. Null if you have not set one.
  double? get expectedPrice => _expectedPrice;

  String? get userName => _userName;
  String? get farmName => _farmName;

  /// When you last made a backup. Null if you never have.
  DateTime? get lastBackup => _lastBackup;

  /// The vaccines every new batch starts with.
  List<VaccineStep> get vaccineProgram => _program ?? VaccineProgram.defaults;

  /// Your weekly weight and FCR targets, one for each of weeks 1 to 6.
   List<WeeklyTarget> get targets => _targets ?? TargetProgram.uyoya;

  bool get hasTargets => targets.any((t) => !t.isEmpty);

  Future<void> load() async {
    final price = await _repo.get(_expectedPriceKey);
    _expectedPrice = price == null ? null : double.tryParse(price);
    _userName = await _repo.get(_userNameKey);
    _farmName = await _repo.get(_farmNameKey);
    final backup = await _repo.get(_lastBackupKey);
    _lastBackup = backup == null ? null : DateTime.tryParse(backup);
    _program = _decodeProgram(await _repo.get(_programKey));
    _targets = _decodeTargets(await _repo.get(_targetsKey));
    notifyListeners();
  }

  /// Saves your expected selling price. Pass null to clear it.
  Future<void> setExpectedPrice(double? price) async {
    _expectedPrice = price;
    notifyListeners();
    if (price == null) {
      await _repo.remove(_expectedPriceKey);
    } else {
      await _repo.set(_expectedPriceKey, price.toString());
    }
  }

  /// Saves your name and farm name. An empty value clears it.
  Future<void> setProfile({String? name, String? farmName}) async {
    _userName = _clean(name);
    _farmName = _clean(farmName);
    notifyListeners();
    await _save(_userNameKey, _userName);
    await _save(_farmNameKey, _farmName);
  }

  Future<void> setLastBackup(DateTime when) async {
    _lastBackup = when;
    notifyListeners();
    await _repo.set(_lastBackupKey, when.toIso8601String());
  }

  /// Saves your vaccination program, with the earliest day first.
  Future<void> setVaccineProgram(List<VaccineStep> steps) async {
    final sorted = [...steps]..sort((a, b) => a.day.compareTo(b.day));
    _program = sorted;
    notifyListeners();
    await _repo.set(
      _programKey,
      jsonEncode([for (final s in sorted) s.toJson()]),
    );
  }

  /// Saves your weekly targets (exactly six weeks).
  Future<void> setTargets(List<WeeklyTarget> targets) async {
    _targets = targets;
    notifyListeners();
    await _repo.set(
      _targetsKey,
      jsonEncode([for (final t in targets) t.toJson()]),
    );
  }

  List<VaccineStep>? _decodeProgram(String? raw) {
    if (raw == null) return null;
    try {
      final list = jsonDecode(raw) as List;
      return [
        for (final item in list)
          VaccineStep.fromJson(item as Map<String, dynamic>),
      ];
    } catch (_) {
      return null; // unreadable, so fall back to the default program
    }
  }

  List<WeeklyTarget>? _decodeTargets(String? raw) {
    if (raw == null) return null;
    try {
      final list = jsonDecode(raw) as List;
      final parsed = [
        for (final item in list)
          WeeklyTarget.fromJson(item as Map<String, dynamic>),
      ];
      // Always exactly six weeks.
      return [
        for (var i = 0; i < TargetProgram.weeks; i++)
          i < parsed.length ? parsed[i] : const WeeklyTarget(),
      ];
    } catch (_) {
      return null;
    }
  }

  String? _clean(String? text) {
    final t = text?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  Future<void> _save(String key, String? value) async {
    if (value == null) {
      await _repo.remove(key);
    } else {
      await _repo.set(key, value);
    }
  }
}