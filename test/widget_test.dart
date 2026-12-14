import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:witdget/main.dart';
import 'package:witdget/models/sensor_snapshot.dart';
import 'package:witdget/models/energy_telemetry.dart';
import 'package:witdget/services/esp32_service.dart';
import 'package:witdget/services/energy_data_service.dart';
import 'package:witdget/services/daily_energy_store.dart';
import 'package:witdget/services/auth_service.dart';
import 'package:witdget/services/host_store.dart';
import 'package:witdget/services/sensor_data_service.dart';
import 'package:witdget/theme/space_theme.dart';

class FakeEsp32Service extends Esp32Service {
  int fetchCount = 0;

  @override
  Future<SensorSnapshot> fetchSensor() async {
    fetchCount++;
    return SensorSnapshot.fromJson({
      'suhu': 28.5,
      'udara': 65,
      'tanah': 2100,
      'hujan': 3100,
      'gas': 250,
      'kamar': 0,
      'tengah': 1,
      'dapur': 0,
      'depan': 1,
      'art': 0,
      'relay': 0,
    });
  }

  @override
  Future<void> setLight(String room, bool isOn, int brightness) async {}

  @override
  Future<void> setRelay(bool isOn) async {}

  @override
  void dispose() {}
}

class FailingCommandEsp32Service extends FakeEsp32Service {
  @override
  Future<void> setRelay(bool isOn) async {
    throw const Esp32Exception('Hub mati.');
  }
}

class CountingSensorDataService extends MemorySensorDataService {
  CountingSensorDataService()
    : super(
        latest: SensorSnapshot.fromJson({
          'suhu': 28.5,
          'udara': 65,
          'tanah': 2100,
          'hujan': 3100,
          'gas': 250,
          'kamar': false,
          'tengah': true,
          'dapur': false,
          'depan': true,
          'art': false,
          'relay': false,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        }),
      );

  int latestFetchCount = 0;

  @override
  Future<SensorSnapshot> fetchLatest() {
    latestFetchCount++;
    return super.fetchLatest();
  }
}

void main() {
  EnergyTelemetryBundle energyBundle({double todayKwh = 1.25}) =>
      EnergyTelemetryBundle(
        latest: EnergyTelemetryLatest(
          watts: 91.5,
          todayKwh: todayKwh,
          peakWatts: 120,
          activeDeviceCount: 3,
          date: DateTime.now(),
          timestamp: DateTime.now(),
        ),
        daily: [
          EnergyDailyTelemetry(
            date: DateTime.now(),
            kwh: todayKwh,
            peakWatts: 120,
            updatedAt: DateTime.now(),
          ),
        ],
        hourly: List<double>.generate(24, (index) => index / 1000),
      );

  test('login layout keeps the approved inset and bounded logo scale', () {
    final source = File('lib/screens/login_screen.dart').readAsStringSync();

    expect(source, contains('EdgeInsets.fromLTRB(24, 60, 24, 28)'));
    expect(source, contains('0.85 + (progress * 0.40)'));
  });

  test('default theme uses the approved maroon palette', () {
    expect(SpaceTheme.monochromePalette.active, const Color(0xFF7A1F35));
    expect(SpaceTheme.monochromePalette.background, const Color(0xFFFFF8F2));
  });

  test('production polling reads ESP32 instead of Firebase latest', () {
    final source = File('lib/screens/home_shell.dart').readAsStringSync();
    expect(source, contains('widget.service.fetchSensor()'));
    expect(source, contains('Duration(seconds: 2)'));
    expect(source, isNot(contains('sensorDataService.fetchLatest()')));
  });

  testWidgets('bottom navigation switches between the three main screens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      NekouseApp(
        service: FakeEsp32Service(),
        energyStore: MemoryDailyEnergyStore(),
        authService: MemoryAuthService(signedIn: true),
        hostStore: MemoryHostStore('192.168.1.10'),
        sensorDataService: CountingSensorDataService(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Perangkat'), findsOneWidget);
    expect(find.textContaining('WILLY'), findsOneWidget);
    expect(find.text('Rumah Smart Space'), findsOneWidget);
    expect(find.text('Penggunaan Listrik'), findsOneWidget);
    expect(find.text('ART'), findsOneWidget);
    expect(find.text('kWh hari ini'), findsOneWidget);
    expect(find.text('Estimasi biaya'), findsOneWidget);

    await tester.tap(find.byTooltip('Kamar'));
    await tester.pumpAndSettle();
    expect(find.text('Kamar'), findsOneWidget);
    expect(find.text('Tengah'), findsNothing);
    expect(find.text('Dapur'), findsNothing);
    expect(find.text('Depan'), findsNothing);
    expect(find.text('ART'), findsNothing);
    expect(find.text('Pompa'), findsNothing);

    await tester.tap(find.text('Semua'));
    await tester.pumpAndSettle();
    expect(find.text('Tengah'), findsOneWidget);
    expect(find.text('Kamar'), findsOneWidget);
    expect(find.text('Dapur'), findsOneWidget);
    expect(find.text('Depan'), findsOneWidget);
    expect(find.text('ART'), findsOneWidget);
    expect(find.text('Pompa'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.show_chart_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Riwayat Sensor'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.bolt_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Konsumsi Listrik'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(find.text('KEAMANAN SENSOR'), findsOneWidget);
    expect(find.byIcon(Icons.settings_outlined), findsOneWidget);
  });

  testWidgets('failed device command immediately marks the hub offline', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      NekouseApp(
        service: FailingCommandEsp32Service(),
        energyStore: MemoryDailyEnergyStore(),
        authService: MemoryAuthService(signedIn: true),
        hostStore: MemoryHostStore('192.168.1.10'),
        sensorDataService: CountingSensorDataService(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Sinkronkan hub'), findsOneWidget);
    final pumpToggle = find.byKey(const ValueKey('pump-toggle'));
    await tester.ensureVisible(pumpToggle);
    await tester.pumpAndSettle();
    await tester.tap(pumpToggle);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 2400));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Sambungkan hub'), findsOneWidget);
  });

  testWidgets(
    'pulling down refreshes live ESP32 data without Firebase latest',
    (tester) async {
      final service = FakeEsp32Service();
      final sensorDataService = CountingSensorDataService();
      await tester.pumpWidget(
        NekouseApp(
          service: service,
          energyStore: MemoryDailyEnergyStore(),
          authService: MemoryAuthService(signedIn: true),
          hostStore: MemoryHostStore('192.168.1.10'),
          sensorDataService: sensorDataService,
        ),
      );
      await tester.pumpAndSettle();
      final beforeRefresh = service.fetchCount;

      expect(find.byType(RefreshIndicator), findsOneWidget);
      await tester.drag(
        find.byKey(const PageStorageKey('control-reference')),
        const Offset(0, 350),
      );
      await tester.pumpAndSettle();

      expect(service.fetchCount, greaterThan(beforeRefresh));
      expect(sensorDataService.latestFetchCount, 0);
    },
  );

  testWidgets('Firebase energy replaces the local fallback on electricity', (
    tester,
  ) async {
    final local = MemoryDailyEnergyStore();
    await local.save(date: DateTime.now(), kwh: 9.9);
    await tester.pumpWidget(
      NekouseApp(
        service: FakeEsp32Service(),
        energyStore: local,
        energyDataService: MemoryEnergyDataService(bundle: energyBundle()),
        authService: MemoryAuthService(signedIn: true),
        hostStore: MemoryHostStore('192.168.1.10'),
        sensorDataService: CountingSensorDataService(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.bolt_outlined));
    await tester.pumpAndSettle();

    expect(find.text('1.25 kWh'), findsOneWidget);
    expect(find.text('9.90 kWh'), findsNothing);
    expect(find.text('Estimasi berdasarkan perangkat aktif'), findsNothing);
  });
}
