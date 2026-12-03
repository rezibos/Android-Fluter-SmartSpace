import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/sensor_history.dart';
import '../theme/space_theme.dart';

double thresholdLabelTop(
  (double, double) bounds,
  double threshold,
  double height,
) {
  const labelHeight = 14.0;
  if (height <= labelHeight || bounds.$2 <= bounds.$1) return 0;
  final ratio = ((bounds.$2 - threshold) / (bounds.$2 - bounds.$1)).clamp(
    0.0,
    1.0,
  );
  return (ratio * height - labelHeight / 2).clamp(0.0, height - labelHeight);
}

class SensorHistoryCard extends StatelessWidget {
  const SensorHistoryCard({
    super.key,
    required this.series,
    required this.range,
  });
  const SensorHistoryCard.loading({super.key})
    : series = null,
      range = HistoryRange.day;

  final SensorSeries? series;
  final HistoryRange range;

  @override
  Widget build(BuildContext context) {
    final value = series;
    if (value == null) return const _HistoryCardSkeleton();
    final danger = value.status == 'BAHAYA';
    final config = _MetricConfig.forMetric(value.metric);
    return Container(
      key: ValueKey('sensor-history-card-${value.metric.name}'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(17, 17, 17, 14),
      decoration: BoxDecoration(
        color: context.space.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.space.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      config.name,
                      style: TextStyle(
                        color: context.space.inkMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .8,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      config.format(value.latest),
                      style: TextStyle(
                        color: context.space.ink,
                        fontSize: 29,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusPill(
                status: value.status,
                danger: danger,
                metric: value.metric,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (value.points.isEmpty)
            SizedBox(
              height: 126,
              child: Center(
                child: Text(
                  'Belum ada data pada periode ini.',
                  style: TextStyle(color: context.space.inkMuted, fontSize: 12),
                ),
              ),
            )
          else
            _HistoryChart(series: value, range: range, config: config),
          const SizedBox(height: 12),
          Divider(height: 1, color: context.space.border.withValues(alpha: .7)),
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                child: _Statistic(
                  'Terendah',
                  config.format(value.minimum),
                  alignment: CrossAxisAlignment.start,
                ),
              ),
              Expanded(
                child: _Statistic(
                  'Rata-rata',
                  config.format(value.average),
                  alignment: CrossAxisAlignment.center,
                ),
              ),
              Expanded(
                child: _Statistic(
                  'Tertinggi',
                  config.format(value.maximum),
                  alignment: CrossAxisAlignment.end,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HistoryCardSkeleton extends StatelessWidget {
  const _HistoryCardSkeleton();
  @override
  Widget build(BuildContext context) => Container(
    height: 258,
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      color: context.space.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: context.space.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _bar(context, 76, 10),
        const SizedBox(height: 10),
        _bar(context, 126, 32),
        const SizedBox(height: 25),
        Expanded(child: _bar(context, double.infinity, double.infinity)),
        const SizedBox(height: 14),
        _bar(context, double.infinity, 22),
      ],
    ),
  );
  Widget _bar(BuildContext context, double width, double height) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: context.space.muted,
      borderRadius: BorderRadius.circular(8),
    ),
  );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.status,
    required this.danger,
    required this.metric,
  });
  final String status;
  final bool danger;
  final SensorMetric metric;
  @override
  Widget build(BuildContext context) {
    final color = danger ? const Color(0xFFA5183E) : const Color(0xFF187E4A);
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Text(
        status,
        key: ValueKey('sensor-history-status-${metric.name}'),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: .2,
        ),
      ),
    );
  }
}

class _Statistic extends StatelessWidget {
  const _Statistic(this.label, this.value, {required this.alignment});
  final String label;
  final String value;
  final CrossAxisAlignment alignment;

  TextAlign get textAlign => switch (alignment) {
    CrossAxisAlignment.center => TextAlign.center,
    CrossAxisAlignment.end => TextAlign.end,
    _ => TextAlign.start,
  };

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: alignment,
    children: [
      Text(
        label,
        textAlign: textAlign,
        style: TextStyle(
          fontSize: 11,
          color: context.space.inkMuted,
          fontWeight: FontWeight.w500,
        ),
      ),
      const SizedBox(height: 3),
      Text(
        value,
        maxLines: 1,
        textAlign: textAlign,
        style: TextStyle(
          color: context.space.ink,
          fontSize: 15,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );
}

class _HistoryChart extends StatelessWidget {
  const _HistoryChart({
    required this.series,
    required this.range,
    required this.config,
  });
  final SensorSeries series;
  final HistoryRange range;
  final _MetricConfig config;
  @override
  Widget build(BuildContext context) {
    final bounds = config.bounds(series);
    return SizedBox(
      height: 160,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 48,
            child: Padding(
              padding: const EdgeInsets.only(right: 8, bottom: 22),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: config
                    .yLabels(bounds)
                    .asMap()
                    .entries
                    .map(
                      (entry) => Text(
                        entry.value,
                        key: ValueKey(
                          'sensor-history-y-label-${series.metric.name}-${entry.key}',
                        ),
                        style: TextStyle(
                          color: context.space.inkMuted,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
          Expanded(
            child: Column(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) => Stack(
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: SensorHistoryLinePainter(
                              series,
                              minimum: bounds.$1,
                              maximum: bounds.$2,
                              lineColor: config.lineColor,
                              gridColor: context.space.border,
                            ),
                          ),
                        ),
                        if (series.threshold != null)
                          Positioned(
                            right: 2,
                            top: thresholdLabelTop(
                              bounds,
                              series.threshold!,
                              constraints.maxHeight,
                            ),
                            child: Container(
                              color: context.space.surface,
                              padding: const EdgeInsets.only(left: 4),
                              child: Text(
                                config.thresholdLabel(series.threshold!),
                                style: const TextStyle(
                                  color: Color(0xFFB33B55),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: _xLabels(series, range)
                      .asMap()
                      .entries
                      .map(
                        (entry) => Text(
                          entry.value,
                          key: ValueKey(
                            'sensor-history-x-label-${series.metric.name}-${entry.key}',
                          ),
                          style: TextStyle(
                            color: context.space.inkMuted,
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<String> _xLabels(SensorSeries series, HistoryRange range) {
    final start = series.rangeStart;
    final end = series.rangeEnd;
    if (start == null || end == null) return const ['', '', '', '', ''];
    final span = end.difference(start);
    final labelCount = range == HistoryRange.live ? 6 : 5;
    return List.generate(labelCount, (index) {
      final time = start.add(
        Duration(milliseconds: span.inMilliseconds * index ~/ (labelCount - 1)),
      );
      if (range == HistoryRange.live || range == HistoryRange.day) {
        final hour = time.hour.toString().padLeft(2, '0');
        final minute = time.minute.toString().padLeft(2, '0');
        return '$hour.$minute';
      }
      return '${time.day}/${time.month}';
    });
  }
}

class SensorHistoryLinePainter extends CustomPainter {
  SensorHistoryLinePainter(
    this.series, {
    required this.minimum,
    required this.maximum,
    required this.lineColor,
    required this.gridColor,
  });
  final SensorSeries series;
  final double minimum;
  final double maximum;
  final Color lineColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = gridColor.withValues(alpha: .65)
      ..strokeWidth = 1;
    for (var index = 0; index < 3; index++) {
      final y = size.height * index / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    double yFor(double value) =>
        size.height - ((value - minimum) / (maximum - minimum)) * size.height;
    if (series.threshold case final threshold?) {
      final paint = Paint()
        ..color = const Color(0xFFD85C74)
        ..strokeWidth = 1.2;
      final y = yFor(threshold).clamp(0.0, size.height);
      for (double x = 0; x < size.width; x += 9) {
        canvas.drawLine(
          Offset(x, y),
          Offset(math.min(x + 5, size.width), y),
          paint,
        );
      }
    }
    final points = series.points;
    if (points.isEmpty) return;
    Offset offsetAt(int index) {
      final from = series.rangeStart;
      final to = series.rangeEnd;
      final x = from == null || to == null || !to.isAfter(from)
          ? (points.length == 1
                ? size.width / 2
                : size.width * index / (points.length - 1))
          : ((points[index].time.millisecondsSinceEpoch -
                        from.millisecondsSinceEpoch) /
                    (to.millisecondsSinceEpoch - from.millisecondsSinceEpoch) *
                    size.width)
                .clamp(0.0, size.width);
      return Offset(x, yFor(points[index].value).clamp(0.0, size.height));
    }

    if (points.length >= 2) {
      final start = offsetAt(0);
      final path = Path()..moveTo(start.dx, start.dy);
      for (var index = 1; index < points.length; index++) {
        final point = offsetAt(index);
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = lineColor
          ..strokeWidth = 2.8
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    final latest = offsetAt(points.length - 1);
    canvas.drawCircle(latest, 4.5, Paint()..color = lineColor);
  }

  @override
  bool shouldRepaint(covariant SensorHistoryLinePainter oldDelegate) =>
      oldDelegate.series != series ||
      oldDelegate.minimum != minimum ||
      oldDelegate.maximum != maximum ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.gridColor != gridColor;
}

class _MetricConfig {
  const _MetricConfig(this.metric, this.name, this.lineColor);
  final SensorMetric metric;
  final String name;
  final Color lineColor;
  static _MetricConfig forMetric(SensorMetric metric) => switch (metric) {
    SensorMetric.gas => _MetricConfig(metric, 'GAS', const Color(0xFF851B3A)),
    SensorMetric.temperature => _MetricConfig(
      metric,
      'SUHU RUANGAN',
      const Color(0xFF851B3A),
    ),
    SensorMetric.humidity => _MetricConfig(
      metric,
      'KELEMBAPAN UDARA',
      const Color(0xFF347FBD),
    ),
    SensorMetric.soil => _MetricConfig(
      metric,
      'KELEMBAPAN TANAH',
      const Color(0xFF29905E),
    ),
    SensorMetric.rain => _MetricConfig(
      metric,
      'SENSOR HUJAN',
      const Color(0xFF347FBD),
    ),
  };
  String format(double? value) {
    if (value == null) return '—';
    return switch (metric) {
      SensorMetric.temperature => '${value.toStringAsFixed(1)}°C',
      SensorMetric.humidity => '${value.round()}%',
      _ => '${value.round()} ADC',
    };
  }

  String thresholdLabel(double value) => metric == SensorMetric.rain
      ? 'Batas hujan ${value.round()}'
      : 'Ambang ${value.round()}';
  (double, double) bounds(SensorSeries series) {
    if (metric == SensorMetric.humidity) return (0, 100);
    if (metric == SensorMetric.gas ||
        metric == SensorMetric.soil ||
        metric == SensorMetric.rain) {
      return (0, 4095);
    }
    final values = series.points.map((point) => point.value).toList();
    if (values.isEmpty) return (20, 35);
    final low = values.reduce(math.min), high = values.reduce(math.max);
    final padding = math.max(1.0, (high - low) * .2);
    return (low - padding, high + padding);
  }

  List<String> yLabels((double, double) bounds) {
    String label(double value) => switch (metric) {
      SensorMetric.temperature => '${value.round()}°',
      SensorMetric.humidity => '${value.round()}%',
      _ => value.round().toString(),
    };
    return [
      label(bounds.$2),
      label((bounds.$1 + bounds.$2) / 2),
      label(bounds.$1),
    ];
  }
}
