import 'dart:typed_data';

import '../data/data_failure.dart';
import '../data/fake_requests.dart';
import 'portfolio_image.dart';
import 'provider_account_repository.dart';
import 'provider_profile.dart';

/// An in-memory [ProviderAccountRepository] for tests. It accepts any bytes
/// as an image.
class FakeProviderAccountRepository
    with FakeRequests
    implements ProviderAccountRepository {
  FakeProviderAccountRepository({
    this.profile,
    List<PortfolioImage> portfolio = const [],
    this.portfolioLimit = 6,
  }) : portfolio = [...portfolio];

  ProviderProfile? profile;
  final List<PortfolioImage> portfolio;
  int portfolioLimit;

  /// The name in the last [submit].
  String? submittedName;

  int _addedImages = 0;

  @override
  Future<ProviderProfile?> getOwnProfile() async {
    await request();
    return profile;
  }

  @override
  Future<void> submit({
    required String fullName,
    required String bio,
    required List<String> categoryIds,
    required List<String> areaIds,
    required Uint8List idFront,
    required Uint8List idBack,
  }) async {
    await request();
    submittedName = fullName;
    _save(ProviderStatus.pending, bio, categoryIds, areaIds);
  }

  @override
  Future<void> update({
    required String bio,
    required List<String> categoryIds,
    required List<String> areaIds,
  }) async {
    await request();
    _save(ProviderStatus.verified, bio, categoryIds, areaIds);
  }

  void _save(
    ProviderStatus status,
    String bio,
    List<String> categoryIds,
    List<String> areaIds,
  ) => profile = ProviderProfile(
    id: profile?.id ?? 'user-1',
    bio: bio,
    status: status,
    categoryIds: categoryIds,
    areaIds: areaIds,
  );

  @override
  Future<List<PortfolioImage>> getPortfolio() async {
    await request();
    return [...portfolio];
  }

  @override
  Future<int> getPortfolioLimit() async {
    await request();
    return portfolioLimit;
  }

  @override
  Future<PortfolioImage> addPortfolioImage(Uint8List bytes) async {
    await request();
    if (portfolio.length >= portfolioLimit) {
      throw const DataFailure('LIMIT_REACHED');
    }
    final name = 'added-${++_addedImages}';
    final image = PortfolioImage(id: name, path: 'user-1/$name.jpg');
    portfolio.add(image);
    return image;
  }

  @override
  Future<void> deletePortfolioImage(PortfolioImage image) async {
    await request();
    portfolio.removeWhere((other) => other.id == image.id);
  }
}
