import '../data/fake_requests.dart';
import 'profile.dart';
import 'profile_repository.dart';

/// An in-memory [ProfileRepository] for tests.
class FakeProfileRepository with FakeRequests implements ProfileRepository {
  FakeProfileRepository({this.profile});

  Profile? profile;

  @override
  Future<Profile?> getOwnProfile() async {
    await request();
    return profile;
  }

  @override
  Future<Profile> completeProfile(String fullName) async {
    await request();
    return profile = Profile(
      id: profile?.id ?? 'user-1',
      fullName: fullName,
      phone: profile?.phone,
    );
  }
}
