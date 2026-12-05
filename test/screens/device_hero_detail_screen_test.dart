import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
    expect(find.text('Samsung'), findsOneWidget);
    expect(find.text('OLED 0,96 inci'), findsNothing);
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

  testWidgets('loads the saved clothesline activation time', (tester) async {
    const channel = MethodChannel('nekouse/app_settings');
    final saved = DateTime(2026, 12, 5, 9, 7);
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          if (call.method == 'loadDeviceLastActivatedAt') {
            return saved.millisecondsSinceEpoch;
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    await tester.pumpWidget(
      _app(
        DeviceHeroDetailScreen.clothesline(
          isOn: false,
          onChanged: (_) async => true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('09:07'), findsOneWidget);
    expect(calls.single.method, 'loadDeviceLastActivatedAt');
    expect(calls.single.arguments, {'deviceId': 'clothesline'});
  });

  testWidgets('saves a successful TV activation time', (tester) async {
    const channel = MethodChannel('nekouse/app_settings');
    final activatedAt = DateTime(2026, 12, 6, 14, 22);
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    await tester.pumpWidget(
      _app(
        DeviceHeroDetailScreen.tv(
          isOn: false,
          now: () => activatedAt,
          onChanged: (_) async => true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hidupkan TV'));
    await tester.pumpAndSettle();

    expect(find.text('14:22'), findsOneWidget);
    expect(calls, hasLength(2));
    expect(calls[0].method, 'loadDeviceLastActivatedAt');
    expect(calls[0].arguments, {'deviceId': 'tv'});
    expect(calls[1].method, 'saveDeviceLastActivatedAt');
    expect(calls[1].arguments, {
      'deviceId': 'tv',
      'millisecondsSinceEpoch': activatedAt.millisecondsSinceEpoch,
    });
  });
}

Widget _app(Widget child) => MaterialApp(
  theme: SpaceTheme.build(SpaceThemeMode.monochrome),
  home: child,
);
