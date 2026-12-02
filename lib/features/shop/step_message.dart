import '../../core/job_status.dart';
import 'data/job.dart';

/// The snackbar after a tap on the next step (design/screens/07): "**Ready.** Maria got a notification.", or
/// "**Ready.** Nobody follows this job yet." Null when this tap didn't move the job (it had already moved: the
/// card just shows where it is now).
({String bold, String rest})? stepMessage(AdvanceResult r) {
  final job = r.job;
  if (!r.moved) return null;
  return switch (job.status) {
    JobStatus.ready when (r.notified ?? 0) > 0 => (bold: 'Ready.', rest: '${job.customerName} got a notification.'),
    JobStatus.ready when job.followersCount == 0 => (bold: 'Ready.', rest: 'Nobody follows this job yet.'),
    JobStatus.ready => (bold: 'Ready.', rest: "The notification couldn't be sent."),
    JobStatus.inProgress => (bold: 'Started.', rest: '${job.item} is in progress.'),
    JobStatus.pickedUp => (bold: 'Picked up.', rest: '${job.item} is done.'),
    JobStatus.received => null,
  };
}
