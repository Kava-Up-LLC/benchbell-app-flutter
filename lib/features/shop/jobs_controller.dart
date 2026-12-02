import '../../core/appambit/analytics.dart';
import '../../core/errors.dart';
import '../../core/job_status.dart';
import '../../core/loadable.dart';
import 'data/job.dart';
import 'data/jobs_repository.dart';

/// The Jobs tab (F3, HU-04): the shop's jobs with counts, a filter, and the one-tap next step.
class JobsController extends LoadableController {
  JobsController({required this.jobs, required this.analytics, String? shopName}) : _shopName = shopName ?? '';

  final JobsRepository jobs;
  final Analytics analytics;

  String _shopName;
  List<Job> _list = const [];
  Map<String, int> _counts = const {};
  JobStatus? _filter;
  final Set<String> _moving = {};
  String? _justReady;

  String get shopName => _shopName;
  List<Job> get list => _list;
  Map<String, int> get counts => _counts;

  /// null = All.
  JobStatus? get filter => _filter;

  /// No jobs at all (not just none under the filter): "No jobs yet".
  bool get isEmpty => loaded && (_counts['all'] ?? 0) == 0;

  /// The button on this card shows a spinner and stays disabled until the cloud answers (spec §7.4).
  bool isMoving(String jobId) => _moving.contains(jobId);

  /// The card this phone just marked Ready: ringed in raspberry (design/screens/07).
  String? get justReady => _justReady;

  @override
  Future<void> fetch() async {
    final page = await jobs.list(filter: _filter);
    _shopName = page.shopName;
    _list = page.jobs;
    _counts = page.counts;
  }

  void setFilter(JobStatus? f) {
    if (f == _filter) return;
    _filter = f;
    _justReady = null;
    load();
  }

  /// One tap: Start work · Mark ready · Picked up. Answers what happened (for the snackbar), or null when the
  /// tap failed (the banner says why) or another tap on this card is still on its way.
  Future<AdvanceResult?> advance(Job job) async {
    if (job.status.next == null || _moving.contains(job.id)) return null;
    _moving.add(job.id);
    notify();
    try {
      final r = await jobs.advance(job);
      _replace(r.job);
      if (r.moved) {
        analytics.track(Events.jobAdvanced, {'to': r.job.status.wire});
        if (r.job.status == JobStatus.ready) _justReady = r.job.id;
      }
      // The counts and the filter changed: read the list again, quietly.
      refresh();
      return r;
    } on AppFailure catch (e) {
      fail(e);
      return null;
    } catch (e) {
      fail(e);
      return null;
    } finally {
      _moving.remove(job.id);
      notify();
    }
  }

  void _replace(Job updated) {
    _list = [for (final j in _list) j.id == updated.id ? updated : j];
  }
}
