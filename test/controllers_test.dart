import 'package:benchbell_app/core/appambit/analytics.dart';
import 'package:benchbell_app/core/errors.dart';
import 'package:benchbell_app/core/job_status.dart';
import 'package:benchbell_app/core/local_store.dart';
import 'package:benchbell_app/features/customer/data/follow_repository.dart';
import 'package:benchbell_app/features/customer/follow_controller.dart';
import 'package:benchbell_app/features/customer/my_repairs_controller.dart';
import 'package:benchbell_app/features/shop/data/jobs_repository.dart';
import 'package:benchbell_app/features/shop/jobs_controller.dart';
import 'package:benchbell_app/features/shop/new_job_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  late FakeCloud cloud;
  late MemoryStore store;
  late RecordingAnalytics analytics;
  late JobsRepository jobs;

  setUp(() {
    cloud = FakeCloud()..shop = {'id': 'shop-00000001', 'name': 'Fix-It Corner'};
    store = MemoryStore(deviceId: me, mode: AppMode.shop, shopId: 'shop-00000001', shopName: 'Fix-It Corner');
    analytics = RecordingAnalytics();
    jobs = JobsRepository(cloud: cloud, store: store);
  });

  group('JobsController', () {
    test('lists the jobs with counts; a filter reads again', () async {
      cloud.addJob(status: 'in_progress');
      cloud.addJob(code: 'K8M2PX', item: 'Lawn mower', status: 'received');
      final c = JobsController(jobs: jobs, analytics: analytics);
      await c.load();
      expect(c.shopName, 'Fix-It Corner');
      expect(c.list.length, 2);
      expect(c.counts['in_progress'], 1);
      c.setFilter(JobStatus.received);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(c.list.map((j) => j.item), ['Lawn mower']);
    });

    test('Mark ready: the job turns Ready, the card is ringed, notified is reported, the step is tracked', () async {
      final j = cloud.addJob(status: 'in_progress');
      cloud.followers[j['id'] as String] = 1;
      final c = JobsController(jobs: jobs, analytics: analytics);
      await c.load();
      final r = await c.advance(c.list.single);
      expect(r!.job.status, JobStatus.ready);
      expect(r.notified, 1);
      expect(r.job.notifiedAt, isNotNull);
      expect(c.justReady, j['id']);
      expect(analytics.events.map((e) => [e.$1, e.$2]), [
        [Events.jobAdvanced, {'to': 'ready'}],
      ]);
    });

    test('a job that already moved comes back as it is now, no second step and nothing tracked', () async {
      final j = cloud.addJob(status: 'in_progress');
      cloud.movedElsewhere.add(j['id'] as String);
      final c = JobsController(jobs: jobs, analytics: analytics);
      await c.load();
      final r = await c.advance(c.list.single);
      expect(r!.job.status, JobStatus.ready);
      expect(r.moved, isFalse);
      expect(analytics.events, isEmpty);
    });

    test('a tap while the first is on its way does nothing; offline shows "No connection"', () async {
      cloud.addJob(status: 'received');
      final c = JobsController(jobs: jobs, analytics: analytics);
      await c.load();
      final job = c.list.single;
      final first = c.advance(job);
      expect(c.isMoving(job.id), isTrue);
      expect(await c.advance(job), isNull);
      await first;
      expect(cloud.calls.where((x) => x.startsWith('advance')).length, 1);

      cloud.offline = true;
      expect(await c.advance(c.list.single), isNull);
      expect(c.failure?.kind, FailureKind.noConnection);
      expect(c.failure?.title, 'No connection');
      expect(c.failure?.message, 'Benchbell needs internet to update jobs.');
    });
  });

  group('NewJobController', () {
    test('Create ticket sends the same job id when tapped again after a failure: one job', () async {
      final c = NewJobController(jobs: jobs, analytics: analytics);
      expect(c.canSubmit, isFalse);
      c.update(customerName: 'Maria', item: 'iPhone 13', problem: 'Broken screen');
      expect(c.canSubmit, isTrue);
      cloud.offline = true;
      expect(await c.submit(), isNull);
      expect(c.failure?.isNoConnection, isTrue);
      cloud.offline = false;
      final a = await c.submit();
      final b = await c.submit();
      expect(a!.id, c.jobId);
      expect(b!.id, a.id);
      expect(cloud.jobs.length, 1);
      expect(analytics.events.where((e) => e.$1 == Events.jobCreated).length, 2);
    });
  });

  group('customer', () {
    late FollowRepository follows;
    setUp(() => follows = FollowRepository(cloud: cloud, store: store, platform: 'android'));

    test('6 characters look it up; a wrong code says so; follow tracks how', () async {
      cloud.addJob(status: 'in_progress');
      final c = FollowController(follows: follows, analytics: analytics);
      await c.setCode('r7q 4k');
      expect(c.found, isNull);
      expect(cloud.calls, isEmpty);
      await c.setCode('AAAAAA');
      expect(c.notFound, isTrue);
      await c.setCode('r7q 4k2', via: 'qr');
      expect(c.found?.item, 'iPhone 13');
      expect(c.found?.shopName, 'Fix-It Corner');
      final job = await c.follow();
      expect(job?.code, 'R7Q4K2');
      expect(analytics.events.map((e) => [e.$1, e.$2]), [
        [Events.jobFollowed, {'via': 'qr'}],
      ]);
    });

    test('My repairs puts the job from a notification on top', () async {
      final a = cloud.addJob(status: 'ready');
      cloud.addJob(code: 'K8M2PX', item: 'Lawn mower');
      cloud.following.addAll([cloud.jobs[0]['id'] as String, a['id'] as String]);
      final c = MyRepairsController(follows: follows);
      await c.load();
      expect(c.jobs.first.item, 'Lawn mower');
      c.focus(a['id'] as String);
      expect(c.jobs.first.item, 'iPhone 13');
    });
  });
}
