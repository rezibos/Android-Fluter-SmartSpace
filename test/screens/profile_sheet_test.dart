import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:witdget/screens/detail_screens.dart';
import 'package:witdget/services/profile_service.dart';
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
}
