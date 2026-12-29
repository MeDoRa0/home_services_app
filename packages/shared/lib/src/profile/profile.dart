/// The signed-in user's account, the same one in both apps.
class Profile {
  const Profile({
    required this.id,
    required this.fullName,
    this.phone,
    this.isAdmin = false,
  });

  Profile.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      fullName = json['full_name'] as String,
      phone = json['phone'] as String?,
      isAdmin = json['is_admin'] as bool;

  final String id;
  final String fullName;

  /// With the country code and without `+`. Null for accounts that sign in by
  /// email.
  final String? phone;
  final bool isAdmin;
}
