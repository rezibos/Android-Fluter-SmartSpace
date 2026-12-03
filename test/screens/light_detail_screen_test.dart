import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:witdget/models/room_light.dart';
import 'package:witdget/screens/detail_screens.dart';
import 'package:witdget/theme/space_theme.dart';

void main() {
  test('maps every room to its matching lamp asset', () {
    expect(lightAssetForRoom('tengah'), 'assets/devices/lamp_tengah.png');
    expect(lightAssetForRoom('kamar'), 'assets/devices/lamp_kamar.png');
    expect(lightAssetForRoom('dapur'), 'assets/devices/lamp_dapur.png');
    expect(lightAssetForRoom('depan'), 'assets/devices/lamp_depan.png');
    expect(lightAssetForRoom('art'), 'assets/devices/lamp_art.png');
  });

  testWidgets('renders the room image and forwards light controls', (
    tester,
  ) async {
    final toggles = <bool>[];
    final brightnessChanges = <double>[];
    await tester.pumpWidget(
      _app(onToggle: toggles.add, onBrightness: brightnessChanges.add),
    );

    expect(find.text('Lampu Tengah'), findsOneWidget);
    expect(find.byKey(const ValueKey('brightness-percentage')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('brightness-percentage')),
        matching: find.text('70%'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('light-device-image')), findsOneWidget);
    expect(find.text('Matikan lampu ini'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Lampu Tengah menyala'));
    await tester.pumpAndSettle();
    expect(toggles, [false]);

    await tester.tap(find.bySemanticsLabel('Lampu Tengah mati'));
    await tester.pumpAndSettle();
    expect(toggles, [false, true]);

    final slider = tester.widget<Slider>(find.byType(Slider));
    slider.onChangeEnd!(55);
    expect(brightnessChanges, [55]);
  });
}

Widget _app({
  required ValueChanged<bool> onToggle,
  required ValueChanged<double> onBrightness,
}) => MaterialApp(
  theme: SpaceTheme.build(SpaceThemeMode.monochrome),
  home: LightDetailScreen(
    room: const RoomLight(
      id: 'tengah',
      name: 'Tengah',
      icon: Icons.lightbulb_outline,
      isOn: true,
      brightness: 70,
    ),
    onToggle: onToggle,
    onBrightness: onBrightness,
  ),
);
