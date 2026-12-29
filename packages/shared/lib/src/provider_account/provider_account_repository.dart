import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/data_failure.dart';
import '../data/jpeg_upload.dart';
import '../data/supabase_request.dart';
import 'portfolio_image.dart';
import 'provider_profile.dart';

final providerAccountRepositoryProvider = Provider<ProviderAccountRepository>(
  (ref) => SupabaseProviderAccountRepository(Supabase.instance.client),
);

/// The signed-in provider's registration and portfolio. Images are JPEG bytes
/// of at most 5 MB; others fail with `INVALID_INPUT`. Methods throw only
/// [DataFailure].
abstract interface class ProviderAccountRepository {
  /// Null when the user has not registered as a provider.
  Future<ProviderProfile?> getOwnProfile();

  /// Registers, or sends the registration again after a rejection. The images
  /// are the two sides of the ID card, and cannot be deleted by the user.
  Future<void> submit({
    required String fullName,
    required String bio,
    required List<String> categoryIds,
    required List<String> areaIds,
    required Uint8List idFront,
    required Uint8List idBack,
  });

  /// Only for a verified provider. Needs no new review.
  Future<void> update({
    required String bio,
    required List<String> categoryIds,
    required List<String> areaIds,
  });

  /// Oldest first, as customers see it.
  Future<List<PortfolioImage>> getPortfolio();

  /// How many portfolio images a provider may have.
  Future<int> getPortfolioLimit();

  Future<PortfolioImage> addPortfolioImage(Uint8List bytes);

  Future<void> deletePortfolioImage(PortfolioImage image);
}

class SupabaseProviderAccountRepository implements ProviderAccountRepository {
  const SupabaseProviderAccountRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<ProviderProfile?> getOwnProfile() => guardRequest(() async {
    final row = await _client
        .from('provider_profiles')
        .select(
          'id, bio, status, rejection_reason, '
          'provider_categories(category_id), provider_areas(area_id)',
        )
        .eq('id', requireUserId(_client))
        .maybeSingle();
    return row == null ? null : ProviderProfile.fromJson(row);
  });

  @override
  Future<void> submit({
    required String fullName,
    required String bio,
    required List<String> categoryIds,
    required List<String> areaIds,
    required Uint8List idFront,
    required Uint8List idBack,
  }) => guardRequest(() async {
    // Both are checked first, so a bad one does not leave the other uploaded.
    requireValidJpeg(idFront);
    requireValidJpeg(idBack);
    final frontPath = await _uploadIdentity(idFront);
    final backPath = await _uploadIdentity(idBack);
    await _client.rpc<void>(
      'submit_provider_profile',
      params: {
        'p_full_name': fullName,
        'p_bio': bio,
        'p_category_ids': categoryIds,
        'p_area_ids': areaIds,
        'p_id_front_path': frontPath,
        'p_id_back_path': backPath,
      },
    );
  });

  Future<String> _uploadIdentity(Uint8List bytes) =>
      uploadJpeg(_client, bucket: 'identity', bytes: bytes);

  @override
  Future<void> update({
    required String bio,
    required List<String> categoryIds,
    required List<String> areaIds,
  }) => guardRequest(
    () => _client.rpc<void>(
      'update_provider_profile',
      params: {
        'p_bio': bio,
        'p_category_ids': categoryIds,
        'p_area_ids': areaIds,
      },
    ),
  );

  @override
  Future<List<PortfolioImage>> getPortfolio() => guardRequest(() async {
    final rows = await _client
        .from('portfolio_images')
        .select('id, path')
        .eq('provider_id', requireUserId(_client))
        .order('created_at', ascending: true)
        .order('id', ascending: true);
    return rows.map(PortfolioImage.fromJson).toList();
  });

  @override
  Future<int> getPortfolioLimit() => guardRequest(() async {
    final row = await _client
        .from('settings')
        .select('value')
        .eq('key', 'max_portfolio_images')
        .single();
    return row['value'] as int;
  });

  @override
  Future<PortfolioImage> addPortfolioImage(Uint8List bytes) => guardRequest(
    () async {
      final path = await uploadJpeg(_client, bucket: 'portfolio', bytes: bytes);
      try {
        final id = await guardRequest(
          () => _client.rpc<String>(
            'add_portfolio_image',
            params: {'p_path': path},
          ),
        );
        return PortfolioImage(id: id, path: path);
      } on DataFailure catch (failure) {
        // If only the answer was lost, the image was added and needs its file.
        if (!failure.isNoConnection) await _tryRemovePortfolioFile(path);
        rethrow;
      }
    },
  );

  @override
  Future<void> deletePortfolioImage(PortfolioImage image) =>
      guardRequest(() async {
        await _client.rpc<void>(
          'delete_portfolio_image',
          params: {'p_id': image.id},
        );
        await _tryRemovePortfolioFile(image.path);
      });

  /// Removes a file that nothing refers to. If that fails, the file is only
  /// wasted space, so the user is not told.
  Future<void> _tryRemovePortfolioFile(String path) async {
    try {
      await guardRequest(
        () => _client.storage.from('portfolio').remove([path]),
      );
    } on DataFailure {
      // See above.
    }
  }
}
