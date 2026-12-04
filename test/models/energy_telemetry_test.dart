import 'package:flutter_test/flutter_test.dart';
import 'package:witdget/models/energy_telemetry.dart';

void main() {
  test('parses and orders Firebase energy telemetry', () {
    final bundle = EnergyTelemetryBundle.fromFirebase(
      latest: {
        'watts': 91.5,
        'todayKwh': 1.25,
        'peakWatts': 120,
        'activeDeviceCount': 3,
        'date': '2026-12-04',
        'timestamp': 1796320800000,
      },
      daily: {
        '2026-12-04': {
          'kwh': 1.25,
          'peakWatts': 120,
          'updatedAt': 1796320800000,
        },
        '2026-12-03': {'kwh': .8, 'peakWatts': 100, 'updatedAt': 1796234400000},
      },
      hourly: {
        '03': {'kwh': .12, 'peakWatts': 95, 'updatedAt': 1796252400000},
        '00': {'kwh': .05, 'peakWatts': 80, 'updatedAt': 1796241600000},
      },
    );

    expect(bundle.latest.watts, 91.5);
    expect(bundle.daily.map((record) => record.date.day), [3, 4]);
    expect(bundle.hourly, hasLength(24));
    expect(bundle.hourly[0], .05);
    expect(bundle.hourly[1], 0);
    expect(bundle.hourly[3], .12);
    expect(bundle.hasHourlyData, isTrue);
  });

  test('marks an empty hourly tree as unavailable', () {
    final bundle = EnergyTelemetryBundle.fromFirebase(
      latest: {
        'watts': 10,
        'todayKwh': .1,
        'peakWatts': 10,
        'activeDeviceCount': 0,
        'date': '2026-12-04',
        'timestamp': 1796320800000,
      },
      daily: const {},
      hourly: const {},
    );

    expect(bundle.hasHourlyData, isFalse);
    expect(bundle.hourly, everyElement(0));
  });

  test('accepts hourly records without optional peak watts', () {
    final bundle = EnergyTelemetryBundle.fromFirebase(
      latest: {
        'watts': 10,
        'todayKwh': .1,
        'peakWatts': 10,
        'activeDeviceCount': 0,
        'date': '2026-12-04',
        'timestamp': 1796320800000,
      },
      daily: const {},
      hourly: const {
        '02': {'kwh': .02, 'updatedAt': 1796320800000},
      },
    );

    expect(bundle.hourly[2], .02);
    expect(bundle.hasHourlyData, isTrue);
  });

  test('parses minute telemetry from two date branches', () {
    final samples = EnergyTelemetryBundle.parseMinutes({
      '2026-12-03': {
        '2359': {'todayKwh': 1.2, 'watts': 30, 'timestamp': 1796320740000},
      },
      '2026-12-04': {
        '0000': {'todayKwh': 0, 'watts': 8, 'timestamp': 1796320800000},
      },
    });

    expect(samples, hasLength(2));
    expect(samples.first.timestamp.isBefore(samples.last.timestamp), isTrue);
    expect(samples.last.watts, 8);
  });

  test('rejects invalid dates timestamps and negative values', () {
    Map<String, Object?> latest({
      Object? watts = 10,
      Object? date = '2026-12-04',
      Object? timestamp = 1796320800000,
    }) => {
      'watts': watts,
      'todayKwh': 1,
      'peakWatts': 10,
      'activeDeviceCount': 1,
      'date': date,
      'timestamp': timestamp,
    };

    expect(
      () => EnergyTelemetryBundle.fromFirebase(
        latest: latest(watts: -1),
        daily: const {},
        hourly: const {},
      ),
      throwsA(isA<EnergyDataException>()),
    );
    expect(
      () => EnergyTelemetryBundle.fromFirebase(
        latest: latest(date: '04-12-2026'),
        daily: const {},
        hourly: const {},
      ),
      throwsA(isA<EnergyDataException>()),
    );
    expect(
      () => EnergyTelemetryBundle.fromFirebase(
        latest: latest(timestamp: 0),
        daily: const {},
        hourly: const {},
      ),
      throwsA(isA<EnergyDataException>()),
    );
  });
}
