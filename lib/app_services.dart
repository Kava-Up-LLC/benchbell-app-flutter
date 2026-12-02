import 'package:flutter/foundation.dart';

import 'core/appambit/analytics.dart';
import 'core/appambit/cloud_service.dart';
import 'core/appambit/diagnostics.dart';
import 'core/appambit/push_service.dart';
import 'core/local_store.dart';
import 'features/customer/data/follow_repository.dart';
import 'features/shop/data/jobs_repository.dart';

/// Everything the screens need, built once in main.dart (and with fakes in tests).
class AppServices {
  AppServices({
    required this.cloud,
    required this.analytics,
    required this.diagnostics,
    required this.push,
    required this.store,
    required this.platform,
    required this.share,
  }) : jobs = JobsRepository(cloud: cloud, store: store),
       follows = FollowRepository(cloud: cloud, store: store, platform: platform);

  final CloudService cloud;
  final Analytics analytics;
  final Diagnostics diagnostics;
  final PushService push;
  final LocalStore store;

  /// `ios` or `android`.
  final String platform;

  /// The system share sheet ("Share" on the ticket).
  final Future<void> Function(String text) share;

  final JobsRepository jobs;
  final FollowRepository follows;

  /// The job a tapped notification asked for: My repairs puts it on top.
  final focusedJob = ValueNotifier<String?>(null);

  /// Asks for notifications once, right after the customer follows their first repair (spec §7.3).
  Future<void> askPushOnce() async {
    if (store.askedPush) return;
    await store.markAskedPush();
    await push.requestPermission();
  }
}
