import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

/// The service providers in a category, or all of them for null.
final directoryProvider = FutureProvider.autoDispose
    .family<List<ProviderSummary>, String?>(
      (ref, categoryId) => ref
          .watch(providerDirectoryRepositoryProvider)
          .listProviders(categoryId: categoryId),
      retry: (_, _) => null,
    );

final providerDetailsProvider = FutureProvider.autoDispose
    .family<ProviderDetails, String>(
      (ref, id) =>
          ref.watch(providerDirectoryRepositoryProvider).getProvider(id),
      retry: (_, _) => null,
    );
