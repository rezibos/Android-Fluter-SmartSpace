import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:witdget/models/energy_usage.dart';
import 'package:witdget/models/room_light.dart';
import 'package:witdget/screens/electricity_screen.dart';
import 'package:witdget/services/daily_energy_store.dart';
import 'package:witdget/theme/space_theme.dart';

void main() {
  testWidgets('shows real energy data without the illustrative hourly chart', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SpaceTheme.build(SpaceThemeMode.monochrome),
        home: ElectricityScreen(
          rooms: const [
            RoomLight(
              id: 'tengah',
              name: 'Tengah',
              icon: Icons.lightbulb_outline,
              isOn: true,
              brightness: 50,
            ),
          ],
          relayOn: true,
          energyUsage: const EnergyUsage(
            currentWatts: 82,
            dailyKwh: 1.25,
            activeDeviceCount: 2,
          ),
          hourlyKwh: List<double>.filled(24, 0),
          peakWatts: 82,
          history: [DailyEnergyRecord(date: DateTime.now(), kwh: 1.25)],
          onRefresh: () async {},
        ),
      ),
    );

    expect(find.text('Konsumsi Listrik'), findsOneWidget);
    expect(find.text('1.25 kWh'), findsOneWidget);
    expect(find.text('Hari'), findsOneWidget);
    expect(find.text('Bulan'), findsOneWidget);
    expect(find.text('Riwayat terbaru'), findsOneWidget);
    expect(find.text('Rincian Perangkat'), findsOneWidget);
  });

  testWidgets('custom calendar renders endpoints and connected range bands', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SpaceTheme.build(SpaceThemeMode.monochrome),
        home: ElectricityScreen(
          rooms: const [],
          relayOn: false,
          energyUsage: const EnergyUsage(
            currentWatts: 0,
            dailyKwh: 0,
            activeDeviceCount: 0,
          ),
          hourlyKwh: List<double>.filled(24, 0),
          peakWatts: 0,
          history: const [],
          onRefresh: () async {},
        ),
      ),
    );

    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();

    final today = DateTime.now();
    final rangeStart = DateTime(
      today.year,
      today.month,
      today.day,
    ).subtract(const Duration(days: 2));
    final rangeEnd = DateTime(today.year, today.month, today.day);

    if (today.day < 3) {
      await tester.tap(find.byIcon(Icons.chevron_left_rounded));
      await tester.pump();
    }

    String dateKey(String kind, DateTime date) =>
        '$kind-${date.year}-${date.month}-${date.day}';

    await tester.tap(find.byKey(ValueKey(dateKey('calendar-day', rangeStart))));
    await tester.pump();
    await tester.tap(find.byKey(ValueKey(dateKey('calendar-day', rangeEnd))));
    await tester.pump();

    expect(
      find.byKey(ValueKey(dateKey('range-endpoint', rangeStart))),
      findsOneWidget,
    );
    expect(
      find.byKey(
        ValueKey(
          dateKey('range-band', rangeStart.add(const Duration(days: 1))),
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(ValueKey(dateKey('range-endpoint', rangeEnd))),
      findsOneWidget,
    );
  });

  testWidgets('custom calendar keeps a single-day range as one circle', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SpaceTheme.build(SpaceThemeMode.monochrome),
        home: ElectricityScreen(
          rooms: const [],
          relayOn: false,
          energyUsage: const EnergyUsage(
            currentWatts: 0,
            dailyKwh: 0,
            activeDeviceCount: 0,
          ),
          hourlyKwh: List<double>.filled(24, 0),
          peakWatts: 0,
          history: const [],
          onRefresh: () async {},
        ),
      ),
    );

    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();

    final today = DateTime.now();
    final suffix = '${today.year}-${today.month}-${today.day}';
    expect(find.byKey(ValueKey('range-endpoint-$suffix')), findsOneWidget);
    expect(find.byKey(ValueKey('range-band-$suffix')), findsNothing);
  });

  testWidgets('custom calendar remains usable on a short viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: SpaceTheme.build(SpaceThemeMode.monochrome),
        home: ElectricityScreen(
          rooms: const [],
          relayOn: false,
          energyUsage: const EnergyUsage(
            currentWatts: 0,
            dailyKwh: 0,
            activeDeviceCount: 0,
          ),
          hourlyKwh: List<double>.filled(24, 0),
          peakWatts: 0,
          history: const [],
          onRefresh: () async {},
        ),
      ),
    );

    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Terapkan Rentang'));

    expect(find.text('Terapkan Rentang'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hourly tooltip disappears when the page starts scrolling', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SpaceTheme.build(SpaceThemeMode.monochrome),
        home: ElectricityScreen(
          rooms: const [],
          relayOn: false,
          energyUsage: const EnergyUsage(
            currentWatts: 8,
            dailyKwh: .15,
            activeDeviceCount: 1,
          ),
          hourlyKwh: List<double>.generate(24, (index) => index / 1000),
          peakWatts: 8,
          history: const [],
          onRefresh: () async {},
        ),
      ),
    );

    await tester.tapAt(
      tester.getCenter(find.byKey(const ValueKey('energy-hourly-chart'))),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('energy-hourly-tooltip')), findsOneWidget);

    await tester.drag(
      find.byKey(const PageStorageKey('electricity')),
      const Offset(0, -160),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey('energy-hourly-tooltip')), findsNothing);
  });

  testWidgets('custom calendar keeps dates outside the visible month', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SpaceTheme.build(SpaceThemeMode.monochrome),
        home: ElectricityScreen(
          rooms: const [],
          relayOn: false,
          energyUsage: const EnergyUsage(
            currentWatts: 0,
            dailyKwh: 0,
            activeDeviceCount: 0,
          ),
          hourlyKwh: List<double>.filled(24, 0),
          peakWatts: 0,
          history: const [],
          onRefresh: () async {},
        ),
      ),
    );

    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();

    final today = DateTime.now();
    final firstOfMonth = DateTime(today.year, today.month);
    final leadingDays = firstOfMonth.weekday - 1;
    final outsideDate = leadingDays > 0
        ? firstOfMonth.subtract(const Duration(days: 1))
        : DateTime(today.year, today.month + 1);
    final outsideKey =
        'calendar-day-${outsideDate.year}-${outsideDate.month}-${outsideDate.day}';

    expect(find.byKey(ValueKey(outsideKey)), findsOneWidget);
  });

  testWidgets('custom calendar resets its selection when reopened', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SpaceTheme.build(SpaceThemeMode.monochrome),
        home: ElectricityScreen(
          rooms: const [],
          relayOn: false,
          energyUsage: const EnergyUsage(
            currentWatts: 0,
            dailyKwh: 0,
            activeDeviceCount: 0,
          ),
          hourlyKwh: List<double>.filled(24, 0),
          peakWatts: 0,
          history: const [],
          onRefresh: () async {},
        ),
      ),
    );

    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();

    final today = DateTime.now();
    final todayKey = '${today.year}-${today.month}-${today.day}';
    final earlier = DateTime(
      today.year,
      today.month,
      today.day,
    ).subtract(const Duration(days: 1));
    final earlierKey = '${earlier.year}-${earlier.month}-${earlier.day}';

    await tester.tap(find.byKey(ValueKey('calendar-day-$earlierKey')));
    await tester.pump();
    await tester.tap(find.byKey(ValueKey('calendar-day-$todayKey')));
    await tester.pump();
    await tester.tap(find.text('Terapkan Rentang'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();

    expect(find.byKey(ValueKey('range-endpoint-$todayKey')), findsOneWidget);
    expect(find.byKey(ValueKey('range-endpoint-$earlierKey')), findsNothing);
    expect(find.byKey(ValueKey('range-band-$todayKey')), findsNothing);
  });
}
