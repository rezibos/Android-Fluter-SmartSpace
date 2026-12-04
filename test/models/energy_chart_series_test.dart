import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:witdget/models/energy_chart_series.dart';
import 'package:witdget/models/energy_telemetry.dart';

void main() {
  test('five minute series derives nonnegative minute deltas', () {
    final now = DateTime(2026, 12, 5, 0, 2);
    final samples = [
      EnergyMinuteTelemetry(
        timestamp: DateTime(2026, 12, 4, 23, 59),
        todayKwh: 1,
        watts: 60,
      ),
      EnergyMinuteTelemetry(
        timestamp: DateTime(2026, 12, 5),
        todayKwh: 0,
        watts: 60,
      ),
      EnergyMinuteTelemetry(
        timestamp: DateTime(2026, 12, 5, 0, 1),
        todayKwh: .001,
        watts: 60,
      ),
      EnergyMinuteTelemetry(timestamp: now, todayKwh: .002, watts: 60),
    ];

    final series = EnergyChartSeries.fiveMinutes(samples, now);

    expect(series.points, hasLength(5));
    expect(series.points.every((point) => point.value >= 0), isTrue);
    expect(series.points.last.label, '00:02');
    expect(series.totalKwh, closeTo(.002, .000001));
  });

  test('month year and custom series aggregate daily records', () {
    final records = [
      EnergyDailyTelemetry(
        date: DateTime(2024, 2, 1),
        kwh: 1,
        peakWatts: 10,
        updatedAt: DateTime(2024, 2, 1),
      ),
      EnergyDailyTelemetry(
        date: DateTime(2024, 2, 29),
        kwh: 2,
        peakWatts: 10,
        updatedAt: DateTime(2024, 2, 29),
      ),
      EnergyDailyTelemetry(
        date: DateTime(2024, 3, 1),
        kwh: 3,
        peakWatts: 10,
        updatedAt: DateTime(2024, 3, 1),
      ),
    ];

    expect(
      EnergyChartSeries.month(records, DateTime(2024, 2)).points,
      hasLength(29),
    );
    expect(EnergyChartSeries.year(records, 2024).points[1].value, 3);
    expect(
      EnergyChartSeries.custom(
        records,
        DateTimeRange(start: DateTime(2024, 2, 29), end: DateTime(2024, 3, 1)),
      ).totalKwh,
      5,
    );
  });
}
