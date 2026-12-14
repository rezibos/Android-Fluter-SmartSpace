import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:witdget/models/energy_usage.dart';
import 'package:witdget/models/room_light.dart';
import 'package:witdget/screens/control_screen.dart';
import 'package:witdget/theme/space_theme.dart';

void main() {
  void usePhoneViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  group('greetingForHour', () {
    test('maps boundary hours to the correct local-time greeting', () {
      const cases = {
        0: 'Selamat pagi',
        10: 'Selamat pagi',
        11: 'Selamat siang',
        14: 'Selamat siang',
        15: 'Selamat sore',
        18: 'Selamat sore',
        19: 'Selamat malam',
        23: 'Selamat malam',
      };

      for (final entry in cases.entries) {
        expect(greetingForHour(entry.key), entry.value);
      }
    });
  });

  testWidgets('shows device actions in a bottom sheet and forwards choices', (
    tester,
  ) async {
    usePhoneViewport(tester);
    final choices = <bool>[];
    await tester.pumpWidget(_app(onAllLights: choices.add));

    expect(
      find.byKey(const ValueKey('condition-connection-toggle')),
      findsNothing,
    );

    final actionsButton = find.byKey(const ValueKey('device-actions-button'));
    await tester.ensureVisible(actionsButton);
    await tester.tap(actionsButton);
    await tester.pumpAndSettle();

    expect(find.text('Aksi Lampu'), findsOneWidget);
    expect(find.text('Hidupkan Semua Lampu'), findsOneWidget);
    expect(find.text('Matikan Semua Lampu'), findsOneWidget);

    await tester.tap(find.text('Hidupkan Semua Lampu'));
    await tester.pumpAndSettle();
    expect(choices, [true]);

    await tester.ensureVisible(actionsButton);
    await tester.tap(actionsButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Matikan Semua Lampu'));
    await tester.pumpAndSettle();
    expect(choices, [true, false]);
  });

  testWidgets('does not open device actions while disconnected', (
    tester,
  ) async {
    usePhoneViewport(tester);
    await tester.pumpWidget(_app(connected: false));

    final actionsButton = find.byKey(const ValueKey('device-actions-button'));
    await tester.ensureVisible(actionsButton);
    await tester.tap(actionsButton, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.text('Aksi Lampu'), findsNothing);
  });

  testWidgets('dismisses open device actions when connection drops', (
    tester,
  ) async {
    usePhoneViewport(tester);
    final choices = <bool>[];
    await tester.pumpWidget(_app(onAllLights: choices.add));

    final actionsButton = find.byKey(const ValueKey('device-actions-button'));
    await tester.ensureVisible(actionsButton);
    await tester.tap(actionsButton);
    await tester.pumpAndSettle();
    expect(find.text('Aksi Lampu'), findsOneWidget);

    await tester.pumpWidget(_app(connected: false, onAllLights: choices.add));
    await tester.pumpAndSettle();

    expect(find.text('Aksi Lampu'), findsNothing);
    expect(choices, isEmpty);
  });

  testWidgets('shows the unread notification badge only when requested', (
    tester,
  ) async {
    usePhoneViewport(tester);
    await tester.pumpWidget(_app(hasUnreadNotification: true));
    expect(find.text('+1'), findsOneWidget);

    await tester.pumpWidget(_app());
    expect(find.text('+1'), findsNothing);
  });

  testWidgets('electricity panel opens the electricity page', (tester) async {
    usePhoneViewport(tester);
    var opened = false;
    await tester.pumpWidget(_app(onViewElectricity: () => opened = true));

    await tester.tap(find.text('kWh hari ini'));

    expect(opened, isTrue);
  });

  testWidgets('header greeting uses the current profile username', (
    tester,
  ) async {
    usePhoneViewport(tester);
    await tester.pumpWidget(_app(profileName: 'rezi_batam'));

    expect(find.textContaining('REZI_BATAM'), findsOneWidget);
    expect(find.textContaining('WILLY'), findsNothing);
  });

  testWidgets('shows and controls pump clothesline and TV LCD', (tester) async {
    usePhoneViewport(tester);
    final clotheslineValues = <bool>[];
    final tvValues = <bool>[];
    var clotheslineOpened = false;
    var tvOpened = false;
    await tester.pumpWidget(
      _app(
        onClotheslineToggle: clotheslineValues.add,
        onTvToggle: tvValues.add,
        onClotheslineTap: () => clotheslineOpened = true,
        onTvTap: () => tvOpened = true,
      ),
    );

    expect(find.text('Pompa'), findsOneWidget);
    expect(find.text('Jemuran'), findsOneWidget);
    expect(find.text('TV'), findsOneWidget);
    expect(find.byKey(const ValueKey('Pompa-image')), findsOneWidget);
    expect(find.byKey(const ValueKey('Jemuran-image')), findsOneWidget);
    expect(find.byKey(const ValueKey('TV-image')), findsOneWidget);
    await tester.ensureVisible(
      find.byKey(const ValueKey('clothesline-toggle')),
    );
    await tester.tap(find.byKey(const ValueKey('clothesline-toggle')));
    await tester.tap(find.byKey(const ValueKey('tv-toggle')));

    expect(clotheslineValues, [true]);
    expect(tvValues, [false]);

    await tester.tap(find.byKey(const ValueKey('Jemuran-image')));
    await tester.tap(find.byKey(const ValueKey('TV-image')));
    expect(clotheslineOpened, isTrue);
    expect(tvOpened, isTrue);
  });
}

Widget _app({
  String profileName = 'Willy',
  bool connected = true,
  bool hasUnreadNotification = false,
  ValueChanged<bool>? onAllLights,
  VoidCallback? onViewElectricity,
  ValueChanged<bool>? onClotheslineToggle,
  ValueChanged<bool>? onTvToggle,
  VoidCallback? onClotheslineTap,
  VoidCallback? onTvTap,
}) => MaterialApp(
  theme: SpaceTheme.build(SpaceThemeMode.monochrome),
  home: Scaffold(
    body: ControlScreen(
      profileName: profileName,
      rooms: const [
        RoomLight(
          id: 'tengah',
          name: 'Ruang Tengah',
          icon: Icons.lightbulb_outline,
          isOn: false,
          brightness: 0,
        ),
      ],
      energyUsage: const EnergyUsage(
        currentWatts: 8,
        dailyKwh: 0,
        activeDeviceCount: 0,
      ),
      snapshot: null,
      connected: connected,
      lastUpdated: null,
      gasThreshold: 2000,
      hasUnreadNotification: hasUnreadNotification,
      relayOn: false,
      clotheslineOn: false,
      tvOn: true,
      onLightToggle: (_, _) {},
      onAllLights: onAllLights ?? (_) {},
      onRelayToggle: (_) {},
      onClotheslineToggle: onClotheslineToggle ?? (_) {},
      onTvToggle: onTvToggle ?? (_) {},
      onClotheslineTap: onClotheslineTap ?? () {},
      onTvTap: onTvTap ?? () {},
      onLightTap: (_) {},
      onPumpTap: () {},
      onNotificationsTap: () {},
      onProfileTap: () {},
      onRetry: () async {},
      onViewSensors: () {},
      onViewElectricity: onViewElectricity ?? () {},
    ),
  ),
);
