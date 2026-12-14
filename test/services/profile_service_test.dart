import 'package:flutter_test/flutter_test.dart';
import 'package:witdget/models/user_profile.dart';
import 'package:witdget/services/profile_service.dart';

void main() {
  test('memory profile persists edits for the next load', () async {
    final service = MemoryProfileService();
    const edited = UserProfile(
      username: 'willy_setiawan',
      phone: '+62 812 3456 7890',
    );

    expect(await service.save(edited), same(edited));
    expect(await service.load(), same(edited));
  });

  test('profile payload rejects missing or incorrectly typed fields', () {
    expect(
      () => UserProfile.fromMap({'username': 42, 'phone': '08123456789'}),
      throwsFormatException,
    );
  });

  test('profile payload accepts an optional Firebase photo', () {
    final profile = UserProfile.fromMap({
      'username': 'rezi',
      'phone': '08123456789',
      'photoBase64': 'AQID',
    });

    expect(profile.photoBase64, 'AQID');
  });
}
