import '../catalog/catalog_item.dart';
import '../provider_account/portfolio_image.dart';

/// A provider in the list that customers browse.
class ProviderSummary {
  const ProviderSummary({
    required this.id,
    required this.fullName,
    required this.bio,
    required this.categories,
    this.rating,
    this.reviewsCount = 0,
    this.completedCount = 0,
    this.isNew = false,
  });

  ProviderSummary.fromJson(Map<String, dynamic> json)
    : id = json['provider_id'] as String,
      fullName = json['full_name'] as String,
      bio = json['bio'] as String,
      categories = _parseList(json['categories'], CatalogItem.fromJson),
      rating = (json['rating'] as num?)?.toDouble(),
      reviewsCount = json['reviews_count'] as int,
      completedCount = json['completed_count'] as int,
      isNew = json['is_new'] as bool;

  final String id;
  final String fullName;
  final String bio;
  final List<CatalogItem> categories;

  /// Null when nobody has reviewed the provider.
  final double? rating;
  final int reviewsCount;
  final int completedCount;
  final bool isNew;
}

/// A provider's public page.
class ProviderDetails extends ProviderSummary {
  const ProviderDetails({
    required super.id,
    required super.fullName,
    required super.bio,
    required super.categories,
    super.rating,
    super.reviewsCount,
    super.completedCount,
    super.isNew,
    required this.areas,
    this.portfolio = const [],
  });

  ProviderDetails.fromJson(super.json)
    : areas = _parseList(json['areas'], ServiceArea.fromJson),
      portfolio = _parseList(json['portfolio'], PortfolioImage.fromJson),
      super.fromJson();

  final List<ServiceArea> areas;
  final List<PortfolioImage> portfolio;
}

List<T> _parseList<T>(
  Object? json,
  T Function(Map<String, dynamic> json) fromJson,
) => [for (final item in json! as List) fromJson(item as Map<String, dynamic>)];
