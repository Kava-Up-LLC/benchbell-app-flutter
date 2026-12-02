import '../../../core/appambit/cloud_service.dart';
import '../../../core/job_code.dart';
import '../../../core/local_store.dart';
import 'public_job.dart';

/// The customer's side of Cloud Code: `follow`. No account: the code on the ticket is enough.
class FollowRepository {
  FollowRepository({required this.cloud, required this.store, required this.platform});

  final CloudService cloud;
  final LocalStore store;

  /// `ios` or `android`: where the cloud sends this phone's notifications.
  final String platform;

  Map<String, dynamic> _body(String action, [String? code]) => {
    'device_id': store.deviceId,
    'action': action,
    'platform': platform,
    if (code != null) 'code': JobCode.normalize(code),
  };

  /// The "Found your repair" card. Throws `notFound` for a wrong code.
  Future<PublicJob> peek(String code) async {
    final r = await cloud.call('follow', _body('peek', code));
    return PublicJob.fromJson(Map<String, dynamic>.from(r['job'] as Map));
  }

  /// Follows it (again is a no-op) and saves this phone's push address.
  Future<PublicJob> add(String code) async {
    final r = await cloud.call('follow', _body('add', code));
    return PublicJob.fromJson(Map<String, dynamic>.from(r['job'] as Map));
  }

  /// Every job this phone follows, newest followed first.
  Future<List<PublicJob>> list() async {
    final r = await cloud.call('follow', _body('list'));
    return [for (final j in r['jobs'] as List) PublicJob.fromJson(Map<String, dynamic>.from(j as Map))];
  }
}
