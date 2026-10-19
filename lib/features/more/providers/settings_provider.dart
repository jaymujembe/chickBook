import 'package:flutter/foundation.dart';
import '../../../data/repositories/settings_repository.dart';

class SettingsProvider extends ChangeNotifier {
  SettingsProvider({SettingsRepository? repository})
      : _repo = repository ?? SettingsRepository() {
    load();
  }

  static const _expectedPriceKey = 'expected_price_per_bird';

  final SettingsRepository _repo;

  double? _expectedPrice;

  /// The price per bird you expect to sell at. Null if you have not set one.
  double? get expectedPrice => _expectedPrice;

  Future<void> load() async {
    final raw = await _repo.get(_expectedPriceKey);
    _expectedPrice = raw == null ? null : double.tryParse(raw);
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
}