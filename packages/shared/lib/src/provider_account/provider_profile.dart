enum ProviderStatus { pending, verified, rejected }

/// The signed-in provider's own registration. The name is in `Profile`.
class ProviderProfile {
  const ProviderProfile({
    required this.id,
    required this.bio,
    required this.status,
    this.rejectionReason,
    required this.categoryIds,
    required this.areaIds,
  });

  ProviderProfile.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      bio = json['bio'] as String,
      status = ProviderStatus.values.byName(json['status'] as String),
      rejectionReason = json['rejection_reason'] as String?,
      categoryIds = [
        for (final row in json['provider_categories'] as List)
          row['category_id'] as String,
      ],
      areaIds = [
        for (final row in json['provider_areas'] as List)
          row['area_id'] as String,
      ];

  final String id;
  final String bio;
  final ProviderStatus status;

  /// Set only when [status] is [ProviderStatus.rejected].
  final String? rejectionReason;

  /// May hold ids that are no longer active. The database refuses those when
  /// they are sent back.
  final List<String> categoryIds;

  /// Like [categoryIds], may hold ids that are no longer active.
  final List<String> areaIds;
}
