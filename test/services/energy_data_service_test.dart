import 'package:flutter_test/flutter_test.dart';
import 'package:witdget/models/energy_telemetry.dart';
import 'package:witdget/services/energy_data_service.dart';

void main() {
  final bundle = EnergyTelemetryBundle(
    latest: EnergyTelemetryLatest(
      watts: 20,
      todayKwh: .4,
      peakWatts: 30,
      activeDeviceCount: 1,
      date: DateTime(2026, 12, 4),
      timestamp: DateTime(2026, 12, 4, 12),
    ),
    daily: const [],
    hourly: List<double>.filled(24, 0),
  );

  test(
    'memory service returns deterministic bundle and records range',
    () async {
      final service = MemoryEnergyDataService(bundle: bundle);
      final from = DateTime(2026, 12, 1);
      final to = DateTime(2026, 12, 4);

      expect(await service.fetch(from, to, to), same(bundle));
      expect(service.calls.single.from, from);
      expect(service.calls.single.to, to);
    },
  );

  test('service rejects inverted range', () async {
    final service = MemoryEnergyDataService(bundle: bundle);
    await expectLater(
      service.fetch(
        DateTime(2026, 12, 5),
        DateTime(2026, 12, 4),
        DateTime(2026, 12, 4),
      ),
      throwsA(isA<EnergyDataException>()),
    );
  });

  test('memory service returns minute and ranged daily telemetry', () async {
    final minute = EnergyMinuteTelemetry(
      timestamp: DateTime(2026, 12, 4, 12),
      todayKwh: .4,
      watts: 20,
    );
    final daily = EnergyDailyTelemetry(
      date: DateTime(2026, 12, 4),
      kwh: .4,
      peakWatts: 30,
      updatedAt: DateTime(2026, 12, 4, 12),
    );
    final service = MemoryEnergyDataService(
      bundle: bundle,
      minutes: [minute],
      daily: [daily],
    );

    expect(await service.fetchMinute([DateTime(2026, 12, 4)]), [minute]);
    expect(
      await service.fetchDaily(DateTime(2026, 12, 4), DateTime(2026, 12, 4)),
      [daily],
    );
    expect(service.minuteCalls.single, [DateTime(2026, 12, 4)]);
    expect(service.dailyCalls.single.from, DateTime(2026, 12, 4));
  });
}
