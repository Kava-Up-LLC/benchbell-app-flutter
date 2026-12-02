import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../core/appambit/analytics.dart';
import '../../core/errors.dart';
import 'data/job.dart';
import 'data/jobs_repository.dart';
import 'job_draft.dart';

/// New job (F2, HU-03): customer name, item, problem → Create ticket.
class NewJobController extends ChangeNotifier {
  NewJobController({required this.jobs, required this.analytics});

  final JobsRepository jobs;
  final Analytics analytics;

  /// One id per draft: tapping Create ticket again after a failure sends the same id, so the cloud gives back
  /// the job it may already have saved instead of making a second one (HU-03).
  final String jobId = const Uuid().v4();

  JobDraft _draft = const JobDraft();
  bool _busy = false;
  AppFailure? _failure;

  JobDraft get draft => _draft;
  bool get busy => _busy;
  AppFailure? get failure => _failure;
  bool get canSubmit => !_busy && _draft.isValid;

  void update({String? customerName, String? item, String? problem}) {
    _draft = _draft.copyWith(customerName: customerName, item: item, problem: problem);
    notifyListeners();
  }

  /// The created job (with its code), or null when it failed (the banner says why).
  Future<Job?> submit() async {
    if (!canSubmit) return null;
    _busy = true;
    _failure = null;
    notifyListeners();
    try {
      final job = await jobs.create(_draft, jobId: jobId);
      analytics.track(Events.jobCreated);
      return job;
    } on AppFailure catch (e) {
      _failure = e;
      return null;
    } catch (e) {
      _failure = AppFailure(FailureKind.unexpected, e);
      return null;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }
}
