import '../../../core/job_status.dart';

DateTime? parseTime(Object? v) => v is String ? DateTime.tryParse(v) : null;

/// A job as the shop sees it (spec §6 `Job`).
class Job {
  const Job({
    required this.id,
    required this.code,
    required this.customerName,
    required this.item,
    required this.problem,
    required this.status,
    required this.createdAt,
    this.startedAt,
    this.readyAt,
    this.pickedUpAt,
    this.followersCount = 0,
    this.notifiedAt,
  });

  factory Job.fromJson(Map<String, dynamic> j) => Job(
    id: j['id'] as String,
    code: j['code'] as String,
    customerName: j['customer_name'] as String? ?? '',
    item: j['item'] as String? ?? '',
    problem: j['problem'] as String? ?? '',
    status: JobStatus.fromWire(j['status'] as String?),
    createdAt: parseTime(j['created_at']) ?? DateTime.now(),
    startedAt: parseTime(j['started_at']),
    readyAt: parseTime(j['ready_at']),
    pickedUpAt: parseTime(j['picked_up_at']),
    followersCount: (j['followers_count'] as num?)?.toInt() ?? 0,
    notifiedAt: parseTime(j['notified_at']),
  );

  final String id;
  final String code;
  final String customerName;
  final String item;
  final String problem;
  final JobStatus status;
  final DateTime createdAt;
  final DateTime? startedAt;
  final DateTime? readyAt;
  final DateTime? pickedUpAt;
  final int followersCount;

  /// When the Ready push went out to at least one follower ("Maria was notified · 11:42 am").
  final DateTime? notifiedAt;

  /// When it reached [s], or null if it hasn't yet.
  DateTime? timeOf(JobStatus s) => switch (s) {
    JobStatus.received => createdAt,
    JobStatus.inProgress => startedAt,
    JobStatus.ready => readyAt,
    JobStatus.pickedUp => pickedUpAt,
  };
}

/// What one tap on the next-step button answered: the job as it is now, whether THIS tap moved it, and,
/// when it turned Ready on this tap, how many followers got the push.
class AdvanceResult {
  const AdvanceResult({required this.job, this.moved = true, this.notified, this.failed = 0});

  final Job job;

  /// False when the job had already moved (a double tap, a retry, another device): nothing was sent.
  final bool moved;
  final int? notified;
  final int failed;
}

/// The Jobs tab: the shop, its jobs (filtered) and the counts per status.
class JobsPage {
  const JobsPage({required this.shopName, required this.jobs, required this.counts});

  final String shopName;
  final List<Job> jobs;

  /// `all`, `received`, `in_progress`, `ready`, `picked_up`.
  final Map<String, int> counts;
}
