class UserProfile {
  const UserProfile({
    required this.username,
    required this.phone,
    this.photoBase64,
  });

  final String username;
  final String phone;
  final String? photoBase64;

  factory UserProfile.fromMap(Object? value) {
    if (value is! Map) throw const FormatException('Invalid profile payload');
    final username = value['username'];
    final phone = value['phone'];
    final photoBase64 = value['photoBase64'];
    if (username is! String || phone is! String) {
      throw const FormatException('Invalid profile fields');
    }
    if (photoBase64 != null && photoBase64 is! String) {
      throw const FormatException('Invalid profile photo');
    }
    final normalizedPhoto = (photoBase64 as String?)?.trim();
    return UserProfile(
      username: username,
      phone: phone,
      photoBase64: normalizedPhoto == null || normalizedPhoto.isEmpty
          ? null
          : normalizedPhoto,
    );
  }
}
