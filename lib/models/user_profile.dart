class UserProfile {
  const UserProfile({required this.username, required this.phone});

  final String username;
  final String phone;

  factory UserProfile.fromMap(Object? value) {
    if (value is! Map) throw const FormatException('Invalid profile payload');
    final username = value['username'];
    final phone = value['phone'];
    if (username is! String || phone is! String) {
      throw const FormatException('Invalid profile fields');
    }
    return UserProfile(username: username, phone: phone);
  }
}
