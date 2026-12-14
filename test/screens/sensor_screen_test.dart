import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:witdget/models/sensor_snapshot.dart';
import 'package:witdget/screens/sensor_screen.dart';
import 'package:witdget/services/sensor_data_service.dart';
import 'package:witdget/theme/space_theme.dart';

class RecordingSensorDataService extends MemorySensorDataService {
  RecordingSensorDataService({super.history});

  final calls = <({DateTime from, DateTime to})>[];

  @override
  Future<List<SensorSnapshot>> fetchHistory(DateTime from, DateTime to) {
    calls.add((from: from, to: to));
    return super.fetchHistory(from, to);
  }
}

void main() {
  final now = DateTime(2026, 12, 4, 12);
  final snapshot = SensorSnapshot.fromJson({
    'suhu': 28.3,
    'udara': 67,
    'tanah': 2747,
    'hujan': 4095,
    'gas': 551,
    'timestamp': now.millisecondsSinceEpoch,
  });

  Widget app(SensorDataService service, {bool connected = true}) => MaterialApp(
    theme: SpaceTheme.build(SpaceThemeMode.monochrome),
    home: Scaffold(
      body: SensorScreen(
        sensorDataService: service,
        latest: snapshot,
        connected: connected,
        gasThreshold: 400,
        onRefresh: () async {},
        now: () => now,
      ),
    ),
  );

  testWidgets('shows the approved history layout and five ordered cards', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final service = RecordingSensorDataService(history: [snapshot]);
    await tester.pumpWidget(app(service));
    await tester.pumpAndSettle();

    expect(find.text('5 menit'), findsOneWidget);
    expect(find.text('Minggu'), findsNothing);
    expect(find.text('Bulan'), findsOneWidget);
    expect(find.text('Tahun'), findsOneWidget);
    expect(service.calls, isEmpty);
    expect(find.text('11.55'), findsWidgets);
    expect(find.text('11.56'), findsWidgets);
    expect(find.text('11.57'), findsWidgets);
    expect(find.text('11.58'), findsWidgets);
    expect(find.text('11.59'), findsWidgets);
    expect(find.text('12.00'), findsWidgets);

    expect(find.text('ANALISIS RUANG'), findsOneWidget);
    expect(find.text('Riwayat Sensor'), findsOneWidget);
    expect(find.text('LIVE'), findsNothing);
    expect(find.textContaining('Alarm aktif'), findsNothing);
    expect(find.text('GAS'), findsOneWidget);
    expect(find.text('SUHU RUANGAN'), findsOneWidget);
    expect(find.text('KELEMBAPAN UDARA'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('SENSOR HUJAN'),
      400,
      scrollable: find.byType(Scrollable),
    );
    expect(find.text('KELEMBAPAN TANAH'), findsOneWidget);
    expect(find.text('SENSOR HUJAN'), findsOneWidget);
  });

  testWidgets('switching range requests one month exactly once', (
    tester,
  ) async {
    final service = RecordingSensorDataService(history: [snapshot]);
    await tester.pumpWidget(app(service));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bulan'));
    await tester.pumpAndSettle();

    expect(service.calls, hasLength(1));
    expect(service.calls.last.to, now);
    expect(service.calls.last.from, now.subtract(const Duration(days: 30)));
  });

  testWidgets('failed history can be retried', (tester) async {
    final service = RecordingSensorDataService()
      ..nextFailure = const SensorDataException('gagal');
    await tester.pumpWidget(app(service));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hari'));
    await tester.pumpAndSettle();

    expect(find.text('Riwayat sensor tidak dapat dimuat.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(service.calls, hasLength(1));

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(service.calls, hasLength(2));
  });

  testWidgets('live ESP32 value is separate from Firebase statistics', (
    tester,
  ) async {
    final historical = SensorSnapshot.fromJson({
      'suhu': 25,
      'udara': 50,
      'tanah': 1800,
      'hujan': 3000,
      'gas': 100,
      'timestamp': now
          .subtract(const Duration(hours: 1))
          .millisecondsSinceEpoch,
    });
    final service = RecordingSensorDataService(history: [historical]);
    await tester.pumpWidget(app(service));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hari'));
    await tester.pumpAndSettle();

    expect(find.text('551 ADC'), findsOneWidget);
    expect(find.text('100 ADC'), findsWidgets);
  });

  testWidgets(
    'offline state opens daily history without waiting for live samples',
    (tester) async {
      final historical = SensorSnapshot.fromJson({
        'suhu': 25,
        'udara': 50,
        'tanah': 1800,
        'hujan': 3000,
        'gas': 100,
        'timestamp': now
            .subtract(const Duration(hours: 1))
            .millisecondsSinceEpoch,
      });
      final service = RecordingSensorDataService(history: [historical]);
      await tester.pumpWidget(app(service, connected: false));
      await tester.pumpAndSettle();

      expect(service.calls, hasLength(1));
      expect(service.calls.single.to, now);
      expect(
        service.calls.single.from,
        now.subtract(const Duration(days: 1)),
      );
      expect(find.text('GAS'), findsOneWidget);
      expect(find.text('100 ADC'), findsWidgets);
      expect(find.text('551 ADC'), findsOneWidget);
    },
  );

  testWidgets('connection loss switches a live chart to daily history', (
    tester,
  ) async {
    final historical = SensorSnapshot.fromJson({
      'suhu': 25,
      'udara': 50,
      'tanah': 1800,
      'hujan': 3000,
      'gas': 100,
      'timestamp': now
          .subtract(const Duration(hours: 1))
          .millisecondsSinceEpoch,
    });
    final service = RecordingSensorDataService(history: [historical]);
    await tester.pumpWidget(app(service));
    await tester.pumpAndSettle();
    expect(service.calls, isEmpty);

    await tester.pumpWidget(app(service, connected: false));
    await tester.pumpAndSettle();

    expect(service.calls, hasLength(1));
    expect(find.text('100 ADC'), findsWidgets);
  });
}
