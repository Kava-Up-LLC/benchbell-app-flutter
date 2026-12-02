/// What can go wrong, in the words the screens need.
enum FailureKind { noConnection, badInput, notFound, notYourShop, badStep, forbidden, unexpected }

class AppFailure implements Exception {
  const AppFailure(this.kind, [this.cause, this.data = const {}]);

  /// Maps the `error` a Cloud Code function answers with. [data] is the whole answer (BAD_STEP carries the job
  /// as it is now).
  factory AppFailure.fromCode(String? code, [Map<String, dynamic> data = const {}]) => switch (code) {
    'BAD_INPUT' => AppFailure(FailureKind.badInput, code, data),
    'NOT_FOUND' => AppFailure(FailureKind.notFound, code, data),
    'NOT_YOUR_SHOP' => AppFailure(FailureKind.notYourShop, code, data),
    'BAD_STEP' => AppFailure(FailureKind.badStep, code, data),
    'FORBIDDEN' => AppFailure(FailureKind.forbidden, code, data),
    _ => AppFailure(FailureKind.unexpected, code, data),
  };

  final FailureKind kind;
  final Object? cause;
  final Map<String, dynamic> data;

  bool get isNoConnection => kind == FailureKind.noConnection;

  /// The title of the alert banner.
  String get title => switch (kind) {
    FailureKind.noConnection => 'No connection',
    FailureKind.badInput => 'Check what you wrote',
    FailureKind.notFound => 'Not found',
    FailureKind.notYourShop => 'Not your shop',
    FailureKind.badStep => 'Already moved',
    FailureKind.forbidden => 'This is your own job',
    FailureKind.unexpected => 'Something went wrong',
  };

  /// The line under the title.
  String get message => switch (kind) {
    FailureKind.noConnection => 'Benchbell needs internet to update jobs.',
    FailureKind.badInput => 'Nothing was saved.',
    FailureKind.notFound => 'It may have been removed. Try again.',
    FailureKind.notYourShop => 'Only the shop that made this job can change it.',
    FailureKind.badStep => 'The list shows where it is now.',
    FailureKind.forbidden => 'Your customers follow it on their phones.',
    FailureKind.unexpected => 'Try again in a moment.',
  };

  @override
  String toString() => 'AppFailure($kind, $cause)';
}
