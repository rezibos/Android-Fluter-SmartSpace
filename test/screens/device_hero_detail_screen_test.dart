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
          now: () => DateTime(2026, 12, 6, 14, 22),
        ),
      ),
    );

    expect(find.text('Jemuran'), findsOneWidget);
    expect(find.text('Jemuran Nonaktif'), findsOneWidget);
    expect(find.text('Aktifkan Jemuran'), findsOneWidget);
    expect(find.text('MODE OTOMATIS'), findsOneWidget);
    expect(find.text('Hujan aktif'), findsOneWidget);
    expect(find.text('AKTIF TERAKHIR'), findsOneWidget);
    expect(find.text('--:--'), findsOneWidget);
    expect(find.byKey(const ValueKey('device-control-card')), findsOneWidget);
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
          now: () => DateTime(2026, 12, 6, 14, 22),
          onChanged: (value) async {
            changes.add(value);
            return true;
          },
        ),
      ),
    );

    expect(find.text('TV'), findsOneWidget);
    expect(find.text('TV Nonaktif'), findsOneWidget);
    expect(find.text('Hidupkan TV'), findsOneWidget);
    expect(find.text('KONEKSI LAYAR'), findsOneWidget);
    expect(find.text('OLED 0,96 inci'), findsOneWidget);
    expect(find.text('AKTIF TERAKHIR'), findsOneWidget);
    expect(
      find.image(const AssetImage('assets/devices/tv.png')),
      findsOneWidget,
    );

    await tester.tap(find.text('Hidupkan TV'));
    await tester.pumpAndSettle();

    expect(changes, [true]);
    expect(find.text('TV Aktif'), findsOneWidget);
    expect(find.text('Matikan TV'), findsOneWidget);
    expect(find.text('14:22'), findsOneWidget);
  });

  testWidgets('keeps the previous state when a device command fails', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        DeviceHeroDetailScreen.clothesline(
          isOn: false,
          onChanged: (_) async => false,
          now: () => DateTime(2026, 12, 6, 14, 22),
        ),
      ),
    );

    await tester.tap(find.text('Aktifkan Jemuran'));
    await tester.pumpAndSettle();

    expect(find.text('Jemuran Nonaktif'), findsOneWidget);
    expect(find.text('Aktifkan Jemuran'), findsOneWidget);
  });
}

Widget _app(Widget child) => MaterialApp(
  theme: SpaceTheme.build(SpaceThemeMode.monochrome),
  home: child,
);
