import 'package:flutter/foundation.dart';

import '../../app_services.dart';
import '../../core/appambit/analytics.dart';
import '../../core/errors.dart';
import '../../core/local_store.dart';

/// "What's your shop called?" (F1, HU-02). Shop name 1–40; the button stays disabled while it's empty.
class ShopSetupController extends ChangeNotifier {
  ShopSetupController(this.services);

  final AppServices services;

  static const maxName = 40;

  String _name = '';
  bool _busy = false;
  AppFailure? _failure;

  bool get busy => _busy;
  AppFailure? get failure => _failure;
  bool get canSubmit => !_busy && _name.trim().isNotEmpty && _name.trim().length <= maxName;

  void setName(String v) {
    _name = v;
    notifyListeners();
  }

  /// Creates the shop on this phone and makes it a shop phone for good. True when done.
  Future<bool> submit() async {
    if (!canSubmit) return false;
    _busy = true;
    _failure = null;
    notifyListeners();
    try {
      await services.jobs.createShop(_name.trim());
      await services.store.saveMode(AppMode.shop);
      services.analytics.track(Events.shopCreated);
      return true;
    } on AppFailure catch (e) {
      _failure = e;
      return false;
    } catch (e) {
      _failure = AppFailure(FailureKind.unexpected, e);
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }
}
