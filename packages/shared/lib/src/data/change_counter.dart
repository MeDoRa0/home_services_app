import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Counts the moments when data should be read again: each event of a stream
/// such as a repository's `changes`, and the return of the app to the
/// foreground. A provider that watches the count reads again with each one,
/// and keeps its old value meanwhile.
class ChangeCounter extends Notifier<int> {
  ChangeCounter(this._changesOf);

  /// May watch the repository with the given ref.
  final Stream<void> Function(Ref ref) _changesOf;

  @override
  int build() {
    final subscription = _changesOf(ref).listen((_) => state++);
    final lifecycle = AppLifecycleListener(onResume: () => state++);
    ref
      ..onDispose(subscription.cancel)
      ..onDispose(lifecycle.dispose);
    return 0;
  }
}
