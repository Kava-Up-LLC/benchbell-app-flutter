import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// Shop phone or customer phone (spec §2 rule 1). Chosen once; there is no way to switch in this version.
enum AppMode { shop, customer }

/// What the phone remembers (spec §2 rule 1 + §3): who it is, its mode, its shop (shop phones) and whether
/// it already asked for notifications (customer phones). Jobs are never kept: always online.
abstract interface class LocalStore {
  String get deviceId;
  AppMode? get mode;
  String? get shopId;
  String? get shopName;
  bool get askedPush;

  Future<void> saveMode(AppMode mode);
  Future<void> saveShop({required String id, required String name});
  Future<void> markAskedPush();
}

class PrefsStore implements LocalStore {
  PrefsStore._(this._prefs, this.deviceId);

  static Future<PrefsStore> open() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString('device_id');
    if (id == null) {
      id = const Uuid().v4();
      await prefs.setString('device_id', id);
    }
    return PrefsStore._(prefs, id);
  }

  final SharedPreferences _prefs;

  @override
  final String deviceId;

  @override
  AppMode? get mode => switch (_prefs.getString('mode')) {
    'shop' => AppMode.shop,
    'customer' => AppMode.customer,
    _ => null,
  };
  @override
  String? get shopId => _prefs.getString('shop_id');
  @override
  String? get shopName => _prefs.getString('shop_name');
  @override
  bool get askedPush => _prefs.getBool('asked_push') ?? false;

  @override
  Future<void> saveMode(AppMode mode) => _prefs.setString('mode', mode.name);

  @override
  Future<void> saveShop({required String id, required String name}) async {
    await _prefs.setString('shop_id', id);
    await _prefs.setString('shop_name', name);
  }

  @override
  Future<void> markAskedPush() => _prefs.setBool('asked_push', true);
}

/// For tests: nothing leaves memory.
class MemoryStore implements LocalStore {
  MemoryStore({this.deviceId = 'device-test-0001', this.mode, this.shopId, this.shopName, this.askedPush = false});

  @override
  final String deviceId;
  @override
  AppMode? mode;
  @override
  String? shopId;
  @override
  String? shopName;
  @override
  bool askedPush;

  @override
  Future<void> saveMode(AppMode mode) async => this.mode = mode;

  @override
  Future<void> saveShop({required String id, required String name}) async {
    shopId = id;
    shopName = name;
  }

  @override
  Future<void> markAskedPush() async => askedPush = true;
}
