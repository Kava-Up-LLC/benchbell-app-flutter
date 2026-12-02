import 'package:benchbell_app/app_services.dart';
import 'package:benchbell_app/core/appambit/analytics.dart';
import 'package:benchbell_app/core/appambit/cloud_service.dart';
import 'package:benchbell_app/core/appambit/diagnostics.dart';
import 'package:benchbell_app/core/appambit/push_service.dart';
import 'package:benchbell_app/core/errors.dart';
import 'package:benchbell_app/core/local_store.dart';

const me = 'device-test-0001';

/// A small stand-in for the Cloud Code functions (shop, jobs, advance, follow), with the same answers, in memory.
class FakeCloud implements CloudService {
  bool offline = false;
  final calls = <String>[];
  Map<String, dynamic>? shop;
  final jobs = <Map<String, dynamic>>[];

  /// Followers per job id (how many get the Ready push).
  final followers = <String, int>{};

  /// Job ids this phone follows (customer side).
  final following = <String>[];

  /// The job moved on another device before this phone's tap arrived.
  final movedElsewhere = <String>{};

  static String now() => DateTime.now().toUtc().toIso8601String();

  Map<String, dynamic> addJob({
    String? id,
    String code = 'R7Q4K2',
    String customer = 'Maria',
    String item = 'iPhone 13',
    String problem = 'Broken screen',
    String status = 'received',
  }) {
    final j = <String, dynamic>{
      'id': id ?? 'job-${jobs.length + 1}'.padRight(12, '0'),
      'code': code,
      'customer_name': customer,
      'item': item,
      'problem': problem,
      'status': status,
      'created_at': now(),
      'started_at': status == 'received' ? null : now(),
      'ready_at': status == 'ready' || status == 'picked_up' ? now() : null,
      'picked_up_at': status == 'picked_up' ? now() : null,
      'followers_count': 0,
      'notified_at': null,
    };
    jobs.insert(0, j);
    return j;
  }

  Map<String, dynamic> _public(Map<String, dynamic> j) => {
    for (final k in ['id', 'code', 'item', 'problem', 'status', 'created_at', 'started_at', 'ready_at', 'picked_up_at'])
      k: j[k],
    'shop_name': shop?['name'] ?? 'Fix-It Corner',
  };

  Map<String, dynamic> _withFollowers(Map<String, dynamic> j) => {...j, 'followers_count': followers[j['id']] ?? 0};

  Map<String, dynamic>? _byCode(Object? code) {
    for (final j in jobs) {
      if (j['code'] == code) return j;
    }
    return null;
  }

  @override
  Future<Map<String, dynamic>> call(String function, Map<String, dynamic> body) async {
    calls.add('$function:${body['action'] ?? body['from']}');
    await Future<void>.delayed(Duration.zero);
    if (offline) throw const AppFailure(FailureKind.noConnection);
    switch (function) {
      case 'shop':
        shop ??= {'id': 'shop-00000001', 'name': body['name']};
        return {'ok': true, 'shop': shop};
      case 'jobs':
        switch (body['action']) {
          case 'list':
            final filter = body['filter'] as String? ?? 'all';
            final counts = {'all': jobs.length, 'received': 0, 'in_progress': 0, 'ready': 0, 'picked_up': 0};
            for (final j in jobs) {
              counts[j['status'] as String] = counts[j['status'] as String]! + 1;
            }
            return {
              'ok': true,
              'shop': shop ?? {'id': 'shop-00000001', 'name': 'Fix-It Corner'},
              'jobs': [
                for (final j in jobs)
                  if (filter == 'all' || j['status'] == filter) _withFollowers(j),
              ],
              'counts': counts,
            };
          case 'create':
            final existing = jobs.where((j) => j['id'] == body['job_id']);
            if (existing.isNotEmpty) return {'ok': true, 'job': existing.first};
            final j = addJob(
              id: body['job_id'] as String,
              code: 'K8M2PX',
              customer: body['customer_name'] as String,
              item: body['item'] as String,
              problem: body['problem'] as String,
            );
            return {'ok': true, 'job': j};
          case 'get':
            final j = jobs.firstWhere((j) => j['id'] == body['job_id']);
            return {'ok': true, 'job': _withFollowers(j), 'followers': followers[j['id']] ?? 0};
        }
      case 'advance':
        final j = jobs.firstWhere((j) => j['id'] == body['job_id']);
        const next = {'received': 'in_progress', 'in_progress': 'ready', 'ready': 'picked_up'};
        if (movedElsewhere.remove(j['id'])) j['status'] = next[j['status']];
        if (j['status'] != body['from']) return {'ok': true, 'job': _withFollowers(j), 'moved': false};
        j['status'] = next[body['from']];
        final stamp = {'in_progress': 'started_at', 'ready': 'ready_at', 'picked_up': 'picked_up_at'}[j['status']]!;
        j[stamp] = now();
        if (j['status'] != 'ready') return {'ok': true, 'job': _withFollowers(j), 'moved': true};
        final n = followers[j['id']] ?? 0;
        if (n > 0) j['notified_at'] = j['ready_at'];
        return {'ok': true, 'job': _withFollowers(j), 'moved': true, 'notified': n, 'failed': 0};
      case 'follow':
        switch (body['action']) {
          case 'peek':
          case 'add':
            final j = _byCode(body['code']);
            if (j == null) throw AppFailure.fromCode('NOT_FOUND');
            if (body['action'] == 'add' && !following.contains(j['id'])) {
              following.insert(0, j['id'] as String);
              followers[j['id'] as String] = (followers[j['id']] ?? 0) + 1;
            }
            return {'ok': true, 'job': _public(j)};
          case 'list':
            return {
              'ok': true,
              'jobs': [for (final id in following) _public(jobs.firstWhere((j) => j['id'] == id))],
            };
        }
    }
    throw AppFailure.fromCode('BAD_INPUT');
  }
}

class FakePush implements PushService {
  int asked = 0;
  void Function(Map<String, String> data)? handler;

  @override
  Future<void> start() async {}

  @override
  Future<bool> requestPermission() async {
    asked++;
    return true;
  }

  @override
  void onOpened(void Function(Map<String, String> data) handler) => this.handler = handler;
}

class FakeDiagnostics implements Diagnostics {
  int crashes = 0;

  @override
  void testCrash() => crashes++;
}

AppServices fakeServices(
  FakeCloud cloud, {
  MemoryStore? store,
  FakePush? push,
  FakeDiagnostics? diagnostics,
  RecordingAnalytics? analytics,
  List<String>? shared,
}) => AppServices(
  cloud: cloud,
  analytics: analytics ?? RecordingAnalytics(),
  diagnostics: diagnostics ?? FakeDiagnostics(),
  push: push ?? FakePush(),
  store: store ?? MemoryStore(deviceId: me),
  platform: 'android',
  share: (text) async => shared?.add(text),
);
