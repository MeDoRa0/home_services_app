import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/supabase_request.dart';
import '../provider_account/portfolio_image.dart';
import 'provider_summary.dart';

final providerDirectoryRepositoryProvider =
    Provider<ProviderDirectoryRepository>(
      (ref) => SupabaseProviderDirectoryRepository(Supabase.instance.client),
    );

/// The providers that customers can browse. Methods throw only `DataFailure`.
abstract interface class ProviderDirectoryRepository {
  /// Verified providers, in an order that changes every day. A null filter
  /// means all.
  Future<List<ProviderSummary>> listProviders({
    String? categoryId,
    String? areaId,
  });

  /// A verified provider, or the signed-in user's own page in any status.
  Future<ProviderDetails> getProvider(String providerId);

  /// The public address of [image].
  String imageUrl(PortfolioImage image);
}

class SupabaseProviderDirectoryRepository
    implements ProviderDirectoryRepository {
  const SupabaseProviderDirectoryRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<ProviderSummary>> listProviders({
    String? categoryId,
    String? areaId,
  }) => guardRequest(() async {
    final rows = await _client.rpc<List<Map<String, dynamic>>>(
      'list_providers',
      params: {'p_category_id': categoryId, 'p_area_id': areaId},
    );
    return rows.map(ProviderSummary.fromJson).toList();
  });

  @override
  Future<ProviderDetails> getProvider(String providerId) => guardRequest(
    () async => ProviderDetails.fromJson(
      await _client.rpc<Map<String, dynamic>>(
        'get_provider_public',
        params: {'p_provider_id': providerId},
      ),
    ),
  );

  @override
  String imageUrl(PortfolioImage image) =>
      _client.storage.from('portfolio').getPublicUrl(image.path);
}
