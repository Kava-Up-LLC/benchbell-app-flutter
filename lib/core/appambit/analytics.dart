import 'package:appambit_sdk_flutter/appambit_sdk_flutter.dart';

/// The usage events of spec §8. No names, items or codes in properties.
abstract final class Events {
  static const modeChosen = 'mode_chosen';
  static const shopCreated = 'shop_created';
  static const jobCreated = 'job_created';
  static const jobAdvanced = 'job_advanced';
  static const jobFollowed = 'job_followed';
  static const pushOpened = 'push_opened';
}

abstract interface class Analytics {
  void track(String event, [Map<String, String> properties]);
}

class AppAmbitAnalytics implements Analytics {
  const AppAmbitAnalytics();

  @override
  void track(String event, [Map<String, String> properties = const {}]) {
    AppAmbitSdk.trackEvent(event, properties).catchError((_) {});
  }
}

/// For tests: remembers what was tracked.
class RecordingAnalytics implements Analytics {
  final events = <(String, Map<String, String>)>[];

  @override
  void track(String event, [Map<String, String> properties = const {}]) => events.add((event, properties));
}
