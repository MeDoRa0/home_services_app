import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

final _changesProvider = NotifierProvider.autoDispose<ChangeCounter, int>(
  () => ChangeCounter(
    (ref) => ref.watch(requestRepositoryProvider).ownRequestChanges,
  ),
);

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
