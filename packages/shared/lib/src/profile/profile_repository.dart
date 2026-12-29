import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/supabase_request.dart';
import 'profile.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => SupabaseProfileRepository(Supabase.instance.client),
);

/// The signed-in user's profile. Methods throw only `DataFailure`.
abstract interface class ProfileRepository {
  /// Null until the user saves a name.
  Future<Profile?> getOwnProfile();

  /// Saves the name for the first time, or changes it.
  Future<Profile> completeProfile(String fullName);
}

class SupabaseProfileRepository implements ProfileRepository {
  const SupabaseProfileRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Profile?> getOwnProfile() => guardRequest(() async {
    final row = await _client
        .from('profiles')
        .select('id, full_name, phone, is_admin')
        .eq('id', requireUserId(_client))
        .maybeSingle();
    return row == null ? null : Profile.fromJson(row);
  });

  @override
  Future<Profile> completeProfile(String fullName) => guardRequest(
    () async => Profile.fromJson(
      await _client.rpc<Map<String, dynamic>>(
        'complete_profile',
        params: {'p_full_name': fullName},
      ),
    ),
  );
}
