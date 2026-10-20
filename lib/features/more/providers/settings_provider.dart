import 'package:flutter/foundation.dart';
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

  final SettingsRepository _repo;

  double? _expectedPrice;
  String? _userName;
  String? _farmName;
  DateTime? _lastBackup;

  /// The price per bird you expect to sell at. Null if you have not set one.
  double? get expectedPrice => _expectedPrice;

  String? get userName => _userName;
  String? get farmName => _farmName;

  /// When you last made a backup. Null if you never have.
  DateTime? get lastBackup => _lastBackup;

  Future<void> load() async {
    final price = await _repo.get(_expectedPriceKey);
    _expectedPrice = price == null ? null : double.tryParse(price);
    _userName = await _repo.get(_userNameKey);
    _farmName = await _repo.get(_farmNameKey);
    final backup = await _repo.get(_lastBackupKey);
    _lastBackup = backup == null ? null : DateTime.tryParse(backup);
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