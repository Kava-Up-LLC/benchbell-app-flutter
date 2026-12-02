import 'package:flutter/foundation.dart';

import '../../core/appambit/analytics.dart';
import '../../core/errors.dart';
import '../../core/job_code.dart';
import 'data/follow_repository.dart';
import 'data/public_job.dart';

/// Follow a repair (F4, HU-05/06): 6 code boxes; once 6 characters are in, `peek` shows "Found your repair";
/// **Follow this repair** follows it. A scanned QR fills the code the same way.
class FollowController extends ChangeNotifier {
  FollowController({required this.follows, required this.analytics});

  final FollowRepository follows;
  final Analytics analytics;

  String _code = '';
  PublicJob? _found;
  bool _notFound = false;
  bool _peeking = false;
  bool _busy = false;
  AppFailure? _failure;
  String _via = 'code';
  bool _disposed = false;

  String get code => _code;
  PublicJob? get found => _found;

  /// "No repair with that code."
  bool get notFound => _notFound;
  bool get peeking => _peeking;
  bool get busy => _busy;
  AppFailure? get failure => _failure;
  bool get canFollow => _found != null && !_busy;

  /// What the boxes hold changed (typed or pasted). A full code is looked up right away.
  Future<void> setCode(String raw, {String via = 'code'}) async {
    final code = JobCode.normalize(raw);
    if (code == _code && _found != null) return;
    _code = code;
    _via = via;
    _found = null;
    _notFound = false;
    _failure = null;
    _notify();
    if (JobCode.isComplete(code)) await peek();
  }

  /// Also Retry after "No connection".
  Future<void> peek() async {
    final asked = _code;
    if (!JobCode.isComplete(asked)) return;
    _peeking = true;
    _failure = null;
    _notify();
    try {
      final job = await follows.peek(asked);
      if (asked == _code) _found = job;
    } on AppFailure catch (e) {
      if (asked != _code) return;
      if (e.kind == FailureKind.notFound) {
        _notFound = true;
      } else {
        _failure = e;
      }
    } catch (e) {
      if (asked == _code) _failure = AppFailure(FailureKind.unexpected, e);
    } finally {
      _peeking = false;
      _notify();
    }
  }

  /// Follows the found job. The job, or null when it failed (the banner says why).
  Future<PublicJob?> follow() async {
    final found = _found;
    if (found == null || _busy) return null;
    _busy = true;
    _failure = null;
    _notify();
    try {
      final job = await follows.add(found.code);
      analytics.track(Events.jobFollowed, {'via': _via});
      return job;
    } on AppFailure catch (e) {
      if (e.kind == FailureKind.notFound) {
        _found = null;
        _notFound = true;
      } else {
        _failure = e;
      }
      return null;
    } catch (e) {
      _failure = AppFailure(FailureKind.unexpected, e);
      return null;
    } finally {
      _busy = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
