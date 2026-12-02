import '../../core/loadable.dart';
import 'data/follow_repository.dart';
import 'data/public_job.dart';

/// My repairs (F4, HU-05/07): every job this phone follows, refreshed every 5 seconds. A job opened from a
/// notification goes on top.
class MyRepairsController extends LoadableController {
  MyRepairsController({required this.follows});

  final FollowRepository follows;

  List<PublicJob> _jobs = const [];
  String? _focused;

  /// Newest followed first; the [focus]ed job (a tapped notification) on top.
  List<PublicJob> get jobs {
    final f = _focused;
    if (f == null) return _jobs;
    final top = _jobs.where((j) => j.id == f);
    return [...top, ..._jobs.where((j) => j.id != f)];
  }

  bool get isEmpty => loaded && _jobs.isEmpty;

  @override
  Future<void> fetch() async {
    _jobs = await follows.list();
  }

  void focus(String? jobId) {
    if (jobId == null || jobId == _focused) return;
    _focused = jobId;
    notify();
    refresh();
  }
}
