import '../../core/appambit/analytics.dart';
import '../../core/errors.dart';
import '../../core/loadable.dart';
import 'data/job.dart';
import 'data/jobs_repository.dart';

/// Job detail (HU-04): the stepper with times, who was notified, the reminder note, the ticket again, and the
/// next-step button.
class JobDetailController extends LoadableController {
  JobDetailController({required this.jobs, required this.analytics, required Job job}) : _job = job;

  final JobsRepository jobs;
  final Analytics analytics;

  Job _job;
  bool _moving = false;

  Job get job => _job;
  bool get moving => _moving;

  @override
  Future<void> fetch() async {
    _job = await jobs.get(_job.id);
  }

  Future<AdvanceResult?> advance() async {
    if (_job.status.next == null || _moving) return null;
    _moving = true;
    notify();
    try {
      final r = await jobs.advance(_job);
      _job = r.job;
      if (r.moved) analytics.track(Events.jobAdvanced, {'to': r.job.status.wire});
      return r;
    } on AppFailure catch (e) {
      fail(e);
      return null;
    } catch (e) {
      fail(e);
      return null;
    } finally {
      _moving = false;
      notify();
    }
  }
}
