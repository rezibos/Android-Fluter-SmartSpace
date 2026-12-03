import 'package:flutter_test/flutter_test.dart';
import 'package:witdget/models/sensor_history.dart';
import 'package:witdget/models/sensor_snapshot.dart';

SensorSnapshot sample(DateTime? time, int gas) => SensorSnapshot.fromJson({
  'suhu': 28,
  'udara': 60,
  'tanah': 3000,
  'hujan': 2400,
  'gas': gas,
  if (time != null) 'timestamp': time.millisecondsSinceEpoch,
});

void main() {
  test('ranges use approved bucket sizes', () {
    expect(HistoryRange.live.duration, const Duration(minutes: 5));
    expect(HistoryRange.live.bucketSize, const Duration(seconds: 2));
    expect(HistoryRange.day.bucketSize, const Duration(minutes: 15));
    expect(HistoryRange.month.bucketSize, const Duration(hours: 4));
    expect(HistoryRange.year.duration, const Duration(days: 365));
    expect(HistoryRange.year.bucketSize, const Duration(days: 1));
  });

  test('snapshot can receive a local timestamp without changing readings', () {
    final time = DateTime(2026, 12, 4, 2);
    final original = sample(null, 321);
    final stamped = original.recordedAtTime(time);

    expect(stamped.recordedAt, time);
    expect(stamped.gas, original.gas);
    expect(stamped.temperature, original.temperature);
    expect(stamped.availableSensorKeys, original.availableSensorKeys);
  });

  test('buckets points but keeps raw statistics', () {
    final start = DateTime(2026, 1, 1);
    final series = SensorHistory.build(
      snapshots: [
        sample(start.add(const Duration(minutes: 16)), 500),
        sample(start.add(const Duration(minutes: 1)), 100),
        sample(start.add(const Duration(minutes: 10)), 300),
      ],
      metric: SensorMetric.gas,
      range: HistoryRange.day,
      from: start,
      to: start.add(const Duration(hours: 1)),
      gasThreshold: 400,
    );
    expect(series.points.map((e) => e.value), [200, 500]);
    expect(series.minimum, 100);
    expect(series.average, 300);
    expect(series.maximum, 500);
    expect(series.latest, 500);
    expect(series.status, 'BAHAYA');
  });

  test('missing metric does not fabricate a zero reading', () {
    final start = DateTime(2026, 1, 1);
    final withoutGas = SensorSnapshot.fromJson({
      'suhu': 28,
      'timestamp': start.millisecondsSinceEpoch,
    });
    final series = SensorHistory.build(
      snapshots: [withoutGas],
      metric: SensorMetric.gas,
      range: HistoryRange.day,
      from: start,
      to: start.add(const Duration(hours: 1)),
      gasThreshold: 400,
    );
    expect(series.points, isEmpty);
    expect(series.latest, isNull);
    expect(series.status, '—');
  });

  test(
    'live snapshot updates headline and appends one temporary chart point',
    () {
      final start = DateTime(2026, 1, 1);
      final historical = SensorHistory.build(
        snapshots: [
          sample(start, 100),
          sample(start.add(const Duration(minutes: 15)), 300),
        ],
        metric: SensorMetric.gas,
        range: HistoryRange.day,
        from: start,
        to: start.add(const Duration(hours: 1)),
        gasThreshold: 400,
      );
      final live = SensorSnapshot.fromJson({'gas': 551});

      final displayed = SensorHistory.withLiveSnapshot(
        series: historical,
        snapshot: live,
        gasThreshold: 400,
        liveAt: start.add(const Duration(hours: 1)),
      );

      expect(displayed.latest, 551);
      expect(displayed.status, 'BAHAYA');
      expect(displayed.points, hasLength(historical.points.length + 1));
      expect(
        displayed.points.sublist(0, historical.points.length),
        historical.points,
      );
      expect(displayed.points.last.value, 551);
      expect(displayed.points.last.time, start.add(const Duration(hours: 1)));
      expect(displayed.minimum, historical.minimum);
      expect(displayed.average, historical.average);
      expect(displayed.maximum, historical.maximum);
    },
  );

  test('missing live snapshot never falls back to Firebase current value', () {
    final start = DateTime(2026, 1, 1);
    final historical = SensorHistory.build(
      snapshots: [sample(start, 300)],
      metric: SensorMetric.gas,
      range: HistoryRange.day,
      from: start,
      to: start.add(const Duration(hours: 1)),
      gasThreshold: 400,
    );

    final displayed = SensorHistory.withLiveSnapshot(
      series: historical,
      snapshot: null,
      gasThreshold: 400,
      liveAt: start.add(const Duration(hours: 1)),
    );

    expect(displayed.latest, isNull);
    expect(displayed.status, '—');
    expect(displayed.minimum, 300);
  });
}
