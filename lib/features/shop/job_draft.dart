/// The New job form, in plain Dart (spec §2 rule 4): customer name 1–40, item 1–40, problem 1–120, all
/// required. Counted after trimming, the way the cloud counts.
class JobDraft {
  const JobDraft({this.customerName = '', this.item = '', this.problem = ''});

  static const maxName = 40;
  static const maxItem = 40;
  static const maxProblem = 120;

  final String customerName;
  final String item;
  final String problem;

  static bool _fits(String v, int max) {
    final t = v.trim();
    return t.isNotEmpty && t.length <= max;
  }

  bool get isValid => _fits(customerName, maxName) && _fits(item, maxItem) && _fits(problem, maxProblem);

  JobDraft copyWith({String? customerName, String? item, String? problem}) => JobDraft(
    customerName: customerName ?? this.customerName,
    item: item ?? this.item,
    problem: problem ?? this.problem,
  );

  /// The hint under the form: what the customer will get when the shop taps Mark ready.
  String get readyPreview {
    final item = this.item.trim().isEmpty ? 'repair' : this.item.trim();
    return 'Your $item is ready for pickup';
  }

  String get customerOrDefault => customerName.trim().isEmpty ? 'the customer' : customerName.trim();
}
