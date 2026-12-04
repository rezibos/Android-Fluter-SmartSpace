import 'package:flutter/material.dart';

import 'energy_telemetry.dart';

class EnergyChartPoint {
  const EnergyChartPoint({
    required this.value,
    required this.label,
    required this.tooltip,
  });

  final double value;
  final String label;
  final String tooltip;
}

class EnergyChartSeries {
  const EnergyChartSeries(this.points);

  final List<EnergyChartPoint> points;
  double get totalKwh => points.fold(0, (sum, point) => sum + point.value);

  factory EnergyChartSeries.fiveMinutes(
    List<EnergyMinuteTelemetry> samples,
    DateTime now,
  ) {
    final byMinute = <String, EnergyMinuteTelemetry>{
      for (final sample in samples) _minuteKey(sample.timestamp): sample,
    };
    final end = DateTime(now.year, now.month, now.day, now.hour, now.minute);
    return EnergyChartSeries(
      List.generate(5, (index) {
        final current = end.subtract(Duration(minutes: 4 - index));
        final previous = current.subtract(const Duration(minutes: 1));
        final currentSample = byMinute[_minuteKey(current)];
        final previousSample = byMinute[_minuteKey(previous)];
        final delta = currentSample == null || previousSample == null
            ? 0.0
            : (currentSample.todayKwh - previousSample.todayKwh).clamp(
                0.0,
                double.infinity,
              );
        final label = _clock(current);
        return EnergyChartPoint(
          value: delta,
          label: label,
          tooltip: '$label · ${delta.toStringAsFixed(4)} kWh',
        );
      }),
    );
  }

  factory EnergyChartSeries.day(List<double> hourly) => EnergyChartSeries(
    List.generate(24, (hour) {
      final value = hour < hourly.length ? hourly[hour] : 0.0;
      final label = hour.toString().padLeft(2, '0');
      return EnergyChartPoint(
        value: value,
        label: label,
        tooltip: '$label.00 · ${value.toStringAsFixed(4)} kWh',
      );
    }),
  );

  factory EnergyChartSeries.month(
    List<EnergyDailyTelemetry> records,
    DateTime month,
  ) {
    final days = DateTime(month.year, month.month + 1, 0).day;
    final byDay = {
      for (final record in records)
        if (record.date.year == month.year && record.date.month == month.month)
          record.date.day: record.kwh,
    };
    return EnergyChartSeries(
      List.generate(days, (index) {
        final day = index + 1;
        final value = byDay[day] ?? 0.0;
        return EnergyChartPoint(
          value: value,
          label: '$day',
          tooltip:
              '$day ${_monthName(month.month)} · ${value.toStringAsFixed(2)} kWh',
        );
      }),
    );
  }

  factory EnergyChartSeries.year(List<EnergyDailyTelemetry> records, int year) {
    final totals = List<double>.filled(12, 0);
    for (final record in records) {
      if (record.date.year == year) totals[record.date.month - 1] += record.kwh;
    }
    return EnergyChartSeries(
      List.generate(12, (index) {
        final label = _monthName(index + 1);
        return EnergyChartPoint(
          value: totals[index],
          label: label,
          tooltip: '$label $year · ${totals[index].toStringAsFixed(2)} kWh',
        );
      }),
    );
  }

  factory EnergyChartSeries.custom(
    List<EnergyDailyTelemetry> records,
    DateTimeRange range,
  ) {
    final byDate = _dateKeyRecord(records);
    final points = <EnergyChartPoint>[];
    for (
      var date = DateTime(range.start.year, range.start.month, range.start.day);
      !date.isAfter(range.end);
      date = date.add(const Duration(days: 1))
    ) {
      final value = byDate[_dateKey(date)] ?? 0.0;
      final label = '${date.day}/${date.month}';
      points.add(
        EnergyChartPoint(
          value: value,
          label: label,
          tooltip: '$label/${date.year} · ${value.toStringAsFixed(2)} kWh',
        ),
      );
    }
    return EnergyChartSeries(points);
  }

  static Map<String, double> _dateKeyRecord(
    List<EnergyDailyTelemetry> records,
  ) => {for (final record in records) _dateKey(record.date): record.kwh};

  static String _minuteKey(DateTime date) =>
      '${_dateKey(date)}-${date.hour.toString().padLeft(2, '0')}${date.minute.toString().padLeft(2, '0')}';
  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  static String _clock(DateTime date) =>
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  static String _monthName(int month) => const [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ][month - 1];
}
