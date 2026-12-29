class PortfolioImage {
  const PortfolioImage({required this.id, required this.path});

  PortfolioImage.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      path = json['path'] as String;

  final String id;

  /// The path in Storage. `ProviderDirectoryRepository.imageUrl` gives the
  /// address to show it from.
  final String path;
}
