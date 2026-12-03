import 'sensor_snapshot.dart';

enum HistoryRange {
  live('5 menit', Duration(minutes: 5), Duration(seconds: 2)),
  day('Hari', Duration(hours: 24), Duration(minutes: 15)),
  month('Bulan', Duration(days: 30), Duration(hours: 4)),
  year('Tahun', Duration(days: 365), Duration(days: 1));

  const HistoryRange(this.label, this.duration, this.bucketSize);
  final String label;
  final Duration duration;
  final Duration bucketSize;
}

enum SensorMetric { gas, temperature, humidity, soil, rain }

class SensorPoint {
  const SensorPoint(this.time, this.value);
  final DateTime time;
  final double value;
}

class SensorSeries {
  const SensorSeries({
    required this.metric,
    required this.points,
    required this.latest,
    required this.minimum,
    required this.average,
    required this.maximum,
    required this.status,
    this.threshold,
    this.rangeStart,
    this.rangeEnd,
  });
  final SensorMetric metric;
  final List<SensorPoint> points;
  final double? latest, minimum, average, maximum, threshold;
  final String status;
  final DateTime? rangeStart, rangeEnd;
}

class SensorHistory {
  static SensorSeries withLiveSnapshot({
    required SensorSeries series,
    required SensorSnapshot? snapshot,
    required int gasThreshold,
    required DateTime liveAt,
  }) {
    final key = switch (series.metric) {
      SensorMetric.gas => 'gas',
      SensorMetric.temperature => 'suhu',
      SensorMetric.humidity => 'udara',
      SensorMetric.soil => 'tanah',
      SensorMetric.rain => 'hujan',
    };
    if (snapshot == null || !snapshot.availableSensorKeys.contains(key)) {
      return SensorSeries(
        metric: series.metric,
        points: series.points,
        latest: null,
        minimum: series.minimum,
        average: series.average,
        maximum: series.maximum,
        status: '—',
        threshold: series.threshold,
        rangeStart: series.rangeStart,
        rangeEnd: series.rangeEnd,
      );
    }
    final latest = switch (series.metric) {
      SensorMetric.gas => snapshot.gas.toDouble(),
      SensorMetric.temperature => snapshot.temperature,
      SensorMetric.humidity => snapshot.humidity,
      SensorMetric.soil => snapshot.soil.toDouble(),
      SensorMetric.rain => snapshot.rain.toDouble(),
    };
    final status = switch (series.metric) {
      SensorMetric.gas => latest > gasThreshold ? 'BAHAYA' : 'AMAN',
      SensorMetric.rain => latest < 2500 ? 'HUJAN' : 'CERAH',
      SensorMetric.soil =>
        latest >= 2800
            ? 'KERING'
            : latest <= 1600
            ? 'BASAH'
            : 'NORMAL',
      _ => 'NORMAL',
    };
    final points = List<SensorPoint>.of(series.points);
    final livePoint = SensorPoint(liveAt, latest);
    if (points.isNotEmpty && !liveAt.isAfter(points.last.time)) {
      points[points.length - 1] = livePoint;
    } else {
      points.add(livePoint);
    }
    return SensorSeries(
      metric: series.metric,
      points: points,
      latest: latest,
      minimum: series.minimum,
      average: series.average,
      maximum: series.maximum,
      status: status,
      threshold: series.threshold,
      rangeStart: series.rangeStart,
      rangeEnd: series.rangeEnd,
    );
  }

  static SensorSeries build({
    required List<SensorSnapshot> snapshots,
    required SensorMetric metric,
    required HistoryRange range,
    required DateTime from,
    required DateTime to,
    required int gasThreshold,
  }) {
    final key = switch (metric) {
      SensorMetric.gas => 'gas',
      SensorMetric.temperature => 'suhu',
      SensorMetric.humidity => 'udara',
      SensorMetric.soil => 'tanah',
      SensorMetric.rain => 'hujan',
    };
    final valid =
        snapshots
            .where(
              (s) =>
                  s.recordedAt != null &&
                  s.availableSensorKeys.contains(key) &&
                  !s.recordedAt!.isBefore(from) &&
                  !s.recordedAt!.isAfter(to),
            )
            .toList()
          ..sort((a, b) => a.recordedAt!.compareTo(b.recordedAt!));
    double value(SensorSnapshot s) => switch (metric) {
      SensorMetric.gas => s.gas.toDouble(),
      SensorMetric.temperature => s.temperature,
      SensorMetric.humidity => s.humidity,
      SensorMetric.soil => s.soil.toDouble(),
      SensorMetric.rain => s.rain.toDouble(),
    };
    final raw = valid.map(value).toList();
    final buckets = <int, List<double>>{};
    for (final s in valid) {
      final key =
          s.recordedAt!.millisecondsSinceEpoch ~/
          range.bucketSize.inMilliseconds;
      buckets.putIfAbsent(key, () => []).add(value(s));
    }
    final points = buckets.entries
        .map(
          (e) => SensorPoint(
            DateTime.fromMillisecondsSinceEpoch(
              e.key * range.bucketSize.inMilliseconds,
            ),
            e.value.reduce((a, b) => a + b) / e.value.length,
          ),
        )
        .toList();
    if (raw.isEmpty) {
      return SensorSeries(
        metric: metric,
        points: const [],
        latest: null,
        minimum: null,
        average: null,
        maximum: null,
        status: '—',
        threshold: metric == SensorMetric.gas
            ? gasThreshold.toDouble()
            : metric == SensorMetric.rain
            ? 2500
            : null,
        rangeStart: from,
        rangeEnd: to,
      );
    }
    final min = raw.reduce((a, b) => a < b ? a : b),
        max = raw.reduce((a, b) => a > b ? a : b),
        latest = raw.last;
    final status = switch (metric) {
      SensorMetric.gas => latest > gasThreshold ? 'BAHAYA' : 'AMAN',
      SensorMetric.rain => latest < 2500 ? 'HUJAN' : 'CERAH',
      SensorMetric.soil =>
        latest >= 2800
            ? 'KERING'
            : latest <= 1600
            ? 'BASAH'
            : 'NORMAL',
      _ => 'NORMAL',
    };
    return SensorSeries(
      metric: metric,
      points: points,
      latest: latest,
      minimum: min,
      average: raw.reduce((a, b) => a + b) / raw.length,
      maximum: max,
      status: status,
      threshold: metric == SensorMetric.gas
          ? gasThreshold.toDouble()
          : metric == SensorMetric.rain
          ? 2500
          : null,
      rangeStart: from,
      rangeEnd: to,
    );
  }
}
