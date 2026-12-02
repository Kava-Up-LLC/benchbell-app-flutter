import '../../../core/job_status.dart';
import '../../shop/data/job.dart' show parseTime;

/// A job as the customer sees it (spec §6 `PublicJob`): never the customer's name.
class PublicJob {
  const PublicJob({
    required this.id,
    required this.code,
    required this.item,
    required this.problem,
    required this.status,
    required this.shopName,
    required this.createdAt,
    this.startedAt,
    this.readyAt,
    this.pickedUpAt,
  });

  factory PublicJob.fromJson(Map<String, dynamic> j) => PublicJob(
    id: j['id'] as String,
    code: j['code'] as String,
    item: j['item'] as String? ?? '',
    problem: j['problem'] as String? ?? '',
    status: JobStatus.fromWire(j['status'] as String?),
    shopName: j['shop_name'] as String? ?? '',
    createdAt: parseTime(j['created_at']) ?? DateTime.now(),
    startedAt: parseTime(j['started_at']),
    readyAt: parseTime(j['ready_at']),
    pickedUpAt: parseTime(j['picked_up_at']),
  );

  final String id;
  final String code;
  final String item;
  final String problem;
  final JobStatus status;
  final String shopName;
  final DateTime createdAt;
  final DateTime? startedAt;
  final DateTime? readyAt;
  final DateTime? pickedUpAt;

  DateTime? timeOf(JobStatus s) => switch (s) {
    JobStatus.received => createdAt,
    JobStatus.inProgress => startedAt,
    JobStatus.ready => readyAt,
    JobStatus.pickedUp => pickedUpAt,
  };
}
