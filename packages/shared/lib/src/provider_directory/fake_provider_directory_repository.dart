import '../data/data_failure.dart';
import '../data/fake_requests.dart';
import '../provider_account/portfolio_image.dart';
import 'provider_directory_repository.dart';
import 'provider_summary.dart';

/// An in-memory [ProviderDirectoryRepository] for tests.
class FakeProviderDirectoryRepository
    with FakeRequests
    implements ProviderDirectoryRepository {
  FakeProviderDirectoryRepository({this.providers = const []});

  List<ProviderDetails> providers;

  @override
  Future<List<ProviderSummary>> listProviders({
    String? categoryId,
    String? areaId,
  }) async {
    await request();
    return [
      for (final provider in providers)
        if ((categoryId == null ||
                provider.categories.any((item) => item.id == categoryId)) &&
            (areaId == null || provider.areas.any((item) => item.id == areaId)))
          provider,
    ];
  }

  @override
  Future<ProviderDetails> getProvider(String providerId) async {
    await request();
    return providers.firstWhere(
      (provider) => provider.id == providerId,
      orElse: () => throw const DataFailure('NOT_FOUND'),
    );
  }

  @override
  String imageUrl(PortfolioImage image) => 'https://example.com/${image.path}';
}
