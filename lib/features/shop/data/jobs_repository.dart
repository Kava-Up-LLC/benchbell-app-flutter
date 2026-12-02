import '../../../core/appambit/cloud_service.dart';
import '../../../core/errors.dart';
import '../../../core/job_status.dart';
import '../../../core/local_store.dart';
import '../job_draft.dart';
import 'job.dart';

/// The shop's side of Cloud Code: `shop`, `jobs` and `advance`. Every call carries this phone's device id;
/// only this phone creates and moves its jobs (AGENTS.md rule 4).
class JobsRepository {
  JobsRepository({required this.cloud, required this.store});

  final CloudService cloud;
  final LocalStore store;

  /// Creates this phone's shop (a no-op if it already has one) and remembers it.
  Future<({String id, String name})> createShop(String name) async {
    final r = await cloud.call('shop', {'device_id': store.deviceId, 'action': 'create', 'name': name});
    final shop = Map<String, dynamic>.from(r['shop'] as Map);
    final saved = (id: shop['id'] as String, name: shop['name'] as String);
    await store.saveShop(id: saved.id, name: saved.name);
    return saved;
  }

  /// [filter] is null for All.
  Future<JobsPage> list({JobStatus? filter}) async {
    final r = await cloud.call('jobs', {
      'device_id': store.deviceId,
      'action': 'list',
      'filter': filter?.wire ?? 'all',
    });
    final shop = Map<String, dynamic>.from(r['shop'] as Map);
    final name = shop['name'] as String;
    if (name != store.shopName) await store.saveShop(id: shop['id'] as String, name: name);
    return JobsPage(
      shopName: name,
      jobs: [for (final j in r['jobs'] as List) Job.fromJson(Map<String, dynamic>.from(j as Map))],
      counts: {for (final e in Map<String, dynamic>.from(r['counts'] as Map).entries) e.key: (e.value as num).toInt()},
    );
  }

  /// [jobId] is made once per draft on the phone, so sending it again after a timeout gives back the same job.
  Future<Job> create(JobDraft draft, {required String jobId}) async {
    final r = await cloud.call('jobs', {
      'device_id': store.deviceId,
      'action': 'create',
      'job_id': jobId,
      'customer_name': draft.customerName.trim(),
      'item': draft.item.trim(),
      'problem': draft.problem.trim(),
    });
    return Job.fromJson(Map<String, dynamic>.from(r['job'] as Map));
  }

  Future<Job> get(String jobId) async {
    final r = await cloud.call('jobs', {'device_id': store.deviceId, 'action': 'get', 'job_id': jobId});
    return Job.fromJson(Map<String, dynamic>.from(r['job'] as Map));
  }

  /// One step forward from where the phone saw it. A job that already moved comes back as it is now.
  Future<AdvanceResult> advance(Job job) async {
    try {
      final r = await cloud.call('advance', {'device_id': store.deviceId, 'job_id': job.id, 'from': job.status.wire});
      return AdvanceResult(
        job: Job.fromJson(Map<String, dynamic>.from(r['job'] as Map)),
        moved: r['moved'] != false,
        notified: (r['notified'] as num?)?.toInt(),
        failed: (r['failed'] as num?)?.toInt() ?? 0,
      );
    } on AppFailure catch (e) {
      // Out of step: the cloud sends the job as it is now. Show that instead of an error.
      final now = e.data['job'];
      if (e.kind == FailureKind.badStep && now is Map) {
        return AdvanceResult(job: Job.fromJson(Map<String, dynamic>.from(now)), moved: false);
      }
      rethrow;
    }
  }
}
