import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

/// The signed-in customer's profile, or null until a name is saved. Disposed
/// at sign-out, so the next account never sees it.
final ownProfileProvider =
    AsyncNotifierProvider.autoDispose<OwnProfileController, Profile?>(
      OwnProfileController.new,
      // The error view has its own retry button.
      retry: (_, _) => null,
    );

class OwnProfileController extends AsyncNotifier<Profile?> {
  @override
  Future<Profile?> build() =>
      ref.watch(profileRepositoryProvider).getOwnProfile();

  /// Throws `DataFailure` when the name is not saved.
  Future<void> saveName(String fullName) async {
    final profile = await ref
        .read(profileRepositoryProvider)
        .completeProfile(fullName);
    if (ref.mounted) state = AsyncData(profile);
  }
}
