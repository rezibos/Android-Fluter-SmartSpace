import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:witdget/screens/detail_screens.dart';
import 'package:witdget/services/profile_service.dart';
import 'package:witdget/services/profile_photo_picker.dart';
import 'package:witdget/theme/space_theme.dart';

void main() {
  testWidgets('profile edits are available when the sheet is opened again', (
    tester,
  ) async {
    final profileService = MemoryProfileService();
    await tester.pumpWidget(
      MaterialApp(
        theme: SpaceTheme.build(SpaceThemeMode.monochrome),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                useSafeArea: true,
                isScrollControlled: true,
                showDragHandle: true,
                backgroundColor: context.space.surface,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                builder: (_) => FractionallySizedBox(
                  heightFactor: .88,
                  child: ProfileSheet(
                    profileService: profileService,
                    onLogout: () async {},
                  ),
                ),
              ),
              child: const Text('Buka profil'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka profil'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'willy_batam');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      '+62 812 3456 7890',
    );
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();
    expect(find.text('Profil'), findsNothing);

    await tester.tap(find.text('Buka profil'));
    await tester.pumpAndSettle();
    expect(find.text('willy_batam'), findsWidgets);
    expect(find.text('+62 812 3456 7890'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping avatar uploads the selected gallery photo', (
    tester,
  ) async {
    final profileService = MemoryProfileService();
    final picker = _FakeProfilePhotoPicker(
      ProfilePhotoPickResult.selected(
        PickedProfilePhoto(
          bytes: Uint8List.fromList([1, 2, 3]),
          extension: 'jpg',
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: SpaceTheme.build(SpaceThemeMode.monochrome),
        home: Scaffold(
          body: ProfileSheet(
            profileService: profileService,
            photoPicker: picker,
            onLogout: () async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.camera_alt_rounded), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Ubah foto profil'));
    await tester.pumpAndSettle();

    expect(picker.pickCalls, 1);
    expect(profileService.profile.photoBase64, 'AQID');
    expect(
      find.text('Izin galeri diperlukan untuk memilih foto profil.'),
      findsNothing,
    );
  });

  testWidgets('denied gallery permission shows a clear message', (
    tester,
  ) async {
    final picker = _FakeProfilePhotoPicker(
      const ProfilePhotoPickResult.permissionDenied(),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: SpaceTheme.build(SpaceThemeMode.monochrome),
        home: Scaffold(
          body: ProfileSheet(
            profileService: MemoryProfileService(),
            photoPicker: picker,
            onLogout: () async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Ubah foto profil'));
    await tester.pumpAndSettle();

    expect(
      find.text('Izin galeri diperlukan untuk memilih foto profil.'),
      findsOneWidget,
    );
  });
}

class _FakeProfilePhotoPicker implements ProfilePhotoPicker {
  _FakeProfilePhotoPicker(this.result);

  final ProfilePhotoPickResult result;
  int pickCalls = 0;

  @override
  Future<ProfilePhotoPickResult> pick() async {
    pickCalls++;
    return result;
  }
}
