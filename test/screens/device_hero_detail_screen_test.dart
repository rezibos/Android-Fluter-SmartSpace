import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:witdget/screens/detail_screens.dart';
import 'package:witdget/theme/space_theme.dart';

void main() {
  testWidgets('renders the selected Device Hero design for Jemuran', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        DeviceHeroDetailScreen.clothesline(
          isOn: false,
          onChanged: (_) async => true,
        ),
      ),
    );

    expect(find.text('Jemuran'), findsOneWidget);
    expect(find.text('Siap digunakan'), findsOneWidget);
    expect(find.text('Aktifkan Jemuran'), findsOneWidget);
    expect(find.text('MODE OTOMATIS'), findsOneWidget);
    expect(find.text('Hujan aktif'), findsOneWidget);
    expect(
      find.image(const AssetImage('assets/devices/jemuran.png')),
      findsOneWidget,
    );
  });

  testWidgets('renders TV copy and forwards a successful power command', (
    tester,
  ) async {
    final changes = <bool>[];
    await tester.pumpWidget(
      _app(
        DeviceHeroDetailScreen.tv(
          isOn: false,
          onChanged: (value) async {
            changes.add(value);
            return true;
          },
        ),
      ),
    );

    expect(find.text('TV'), findsOneWidget);
    expect(find.text('Hidupkan TV'), findsOneWidget);
    expect(find.text('KONEKSI LAYAR'), findsOneWidget);
    expect(find.text('OLED 0,96 inci'), findsOneWidget);
    expect(
      find.image(const AssetImage('assets/devices/tv.png')),
      findsOneWidget,
    );

    await tester.tap(find.text('Hidupkan TV'));
    await tester.pumpAndSettle();

    expect(changes, [true]);
    expect(find.text('Sedang aktif'), findsOneWidget);
    expect(find.text('Matikan TV'), findsOneWidget);
  });

  testWidgets('keeps the previous state when a device command fails', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        DeviceHeroDetailScreen.clothesline(
          isOn: false,
          onChanged: (_) async => false,
        ),
      ),
    );

    await tester.tap(find.text('Aktifkan Jemuran'));
    await tester.pumpAndSettle();

    expect(find.text('Siap digunakan'), findsOneWidget);
    expect(find.text('Aktifkan Jemuran'), findsOneWidget);
  });
}

Widget _app(Widget child) => MaterialApp(
  theme: SpaceTheme.build(SpaceThemeMode.monochrome),
  home: child,
);
