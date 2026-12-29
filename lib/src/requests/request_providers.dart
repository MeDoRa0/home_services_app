import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

/// Counts the moments when requests should be read again: a change on the
/// server, a new connection, and the return of the app to the foreground.
final _changesProvider = NotifierProvider.autoDispose<_Changes, int>(
  _Changes.new,
);

class _Changes extends Notifier<int> {
  @override
  int build() {
    final subscription = ref
        .watch(requestRepositoryProvider)
        .ownRequestChanges
        .listen((_) => state++);
    final lifecycle = AppLifecycleListener(onResume: () => state++);
    ref
      ..onDispose(subscription.cancel)
      ..onDispose(lifecycle.dispose);
    return 0;
  }
}

/// The customer's requests without the expired ones, newest first. The old
/// list stays while it is read again.
final ownRequestsProvider = FutureProvider.autoDispose<List<ServiceRequest>>((
  ref,
) {
  ref.watch(_changesProvider);
  return ref.watch(requestRepositoryProvider).getOwnRequests();
}, retry: (_, _) => null);

final requestDetailsProvider = FutureProvider.autoDispose
    .family<RequestDetails, String>((ref, id) {
      ref.watch(_changesProvider);
      return ref.watch(requestRepositoryProvider).getRequest(id);
    }, retry: (_, _) => null);

/// Links to the photos of a request. They never change after it is created, so
/// they are not made again with every change of its status.
final requestPhotosProvider = FutureProvider.autoDispose
    .family<List<String>, String>((ref, id) async {
      final repository = ref.watch(requestRepositoryProvider);
      final details = await ref.read(requestDetailsProvider(id).future);
      return repository.getMediaUrls(details.mediaPaths);
    }, retry: (_, _) => null);
