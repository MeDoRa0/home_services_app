import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

final areasProvider = FutureProvider.autoDispose<List<ServiceArea>>(
  (ref) => ref.watch(catalogRepositoryProvider).getAreas(),
  // The error view has its own retry button.
  retry: (_, _) => null,
);

/// The default one first. Invalidate it after a change.
final savedAddressesProvider = FutureProvider.autoDispose<List<SavedAddress>>(
  (ref) => ref.watch(addressRepositoryProvider).getAddresses(),
  retry: (_, _) => null,
);
