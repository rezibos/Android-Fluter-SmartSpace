class EnergyDataException implements Exception {
  const EnergyDataException(this.message);

  final String message;

  @override
  String toString() => message;
}

class EnergyTelemetryLatest {
  const EnergyTelemetryLatest({
    required this.watts,
    required this.todayKwh,
    required this.peakWatts,
    required this.activeDeviceCount,
    required this.date,
    required this.timestamp,
  });

  final double watts;
  final double todayKwh;
  final double peakWatts;
  final int activeDeviceCount;
  final DateTime date;
  final DateTime timestamp;
}

class EnergyDailyTelemetry {
  const EnergyDailyTelemetry({
    required this.date,
    required this.kwh,
    required this.peakWatts,
    required this.updatedAt,
  });

  final DateTime date;
  final double kwh;
  final double peakWatts;
  final DateTime updatedAt;
}

class EnergyMinuteTelemetry {
  const EnergyMinuteTelemetry({
    required this.timestamp,
    required this.todayKwh,
    required this.watts,
  });

  final DateTime timestamp;
  final double todayKwh;
  final double watts;
}

class EnergyTelemetryBundle {
  const EnergyTelemetryBundle({
    required this.latest,
    required this.daily,
    required this.hourly,
    this.hasHourlyData = true,
  });

  final EnergyTelemetryLatest latest;
  final List<EnergyDailyTelemetry> daily;
  final List<double> hourly;
  final bool hasHourlyData;

  factory EnergyTelemetryBundle.fromFirebase({
    required Object? latest,
    required Object? daily,
    required Object? hourly,
  }) {
    final latestMap = _map(latest, 'latest');
    final latestDate = _date(latestMap['date'], 'latest.date');
    final latestTimestamp = _timestamp(
      latestMap['timestamp'],
      'latest.timestamp',
    );
    final parsedLatest = EnergyTelemetryLatest(
      watts: _nonNegative(latestMap['watts'], 'latest.watts'),
      todayKwh: _nonNegative(latestMap['todayKwh'], 'latest.todayKwh'),
      peakWatts: _nonNegative(latestMap['peakWatts'], 'latest.peakWatts'),
      activeDeviceCount: _integer(
        latestMap['activeDeviceCount'],
        'latest.activeDeviceCount',
      ),
      date: latestDate,
      timestamp: latestTimestamp,
    );

    final parsedDaily = parseDaily(daily);

    final hourlyMap = _map(hourly, 'hourly');
    final hourlyValues = List<double>.filled(24, 0);
    for (final entry in hourlyMap.entries) {
      final hour = int.tryParse(entry.key);
      if (hour == null || hour < 0 || hour > 23 || entry.key.length != 2) {
        throw const EnergyDataException('Jam energi Firebase tidak valid.');
      }
      final value = _map(entry.value, 'hourly.${entry.key}');
      hourlyValues[hour] = _nonNegative(
        value['kwh'],
        'hourly.${entry.key}.kwh',
      );
      if (value.containsKey('peakWatts')) {
        _nonNegative(value['peakWatts'], 'hourly.${entry.key}.peakWatts');
      }
      _timestamp(value['updatedAt'], 'hourly.${entry.key}.updatedAt');
    }

    return EnergyTelemetryBundle(
      latest: parsedLatest,
      daily: parsedDaily,
      hourly: List.unmodifiable(hourlyValues),
      hasHourlyData: hourlyMap.isNotEmpty,
    );
  }

  static List<EnergyDailyTelemetry> parseDaily(Object? value) {
    final parsed = _map(value, 'daily').entries.map((entry) {
      final date = _date(entry.key, 'daily key');
      final value = _map(entry.value, 'daily.${entry.key}');
      return EnergyDailyTelemetry(
        date: date,
        kwh: _nonNegative(value['kwh'], 'daily.${entry.key}.kwh'),
        peakWatts: _nonNegative(
          value['peakWatts'],
          'daily.${entry.key}.peakWatts',
        ),
        updatedAt: _timestamp(
          value['updatedAt'],
          'daily.${entry.key}.updatedAt',
        ),
      );
    }).toList()..sort((first, second) => first.date.compareTo(second.date));
    return List.unmodifiable(parsed);
  }

  static List<EnergyMinuteTelemetry> parseMinutes(Object? value) {
    final samples = <EnergyMinuteTelemetry>[];
    for (final dateEntry in _map(value, 'minute').entries) {
      _date(dateEntry.key, 'minute date');
      for (final minuteEntry in _map(
        dateEntry.value,
        'minute.${dateEntry.key}',
      ).entries) {
        if (!RegExp(r'^([01]\d|2[0-3])[0-5]\d$').hasMatch(minuteEntry.key)) {
          throw const EnergyDataException('Menit energi Firebase tidak valid.');
        }
        final sample = _map(
          minuteEntry.value,
          'minute.${dateEntry.key}.${minuteEntry.key}',
        );
        samples.add(
          EnergyMinuteTelemetry(
            timestamp: _timestamp(sample['timestamp'], 'minute.timestamp'),
            todayKwh: _nonNegative(sample['todayKwh'], 'minute.todayKwh'),
            watts: _nonNegative(sample['watts'], 'minute.watts'),
          ),
        );
      }
    }
    samples.sort(
      (first, second) => first.timestamp.compareTo(second.timestamp),
    );
    return List.unmodifiable(samples);
  }

  static Map<String, Object?> _map(Object? value, String field) {
    if (value is! Map) {
      throw EnergyDataException('$field energi Firebase tidak valid.');
    }
    return value.map((key, entry) => MapEntry(key.toString(), entry));
  }

  static double _nonNegative(Object? value, String field) {
    if (value is! num || !value.toDouble().isFinite || value < 0) {
      throw EnergyDataException('$field energi Firebase tidak valid.');
    }
    return value.toDouble();
  }

  static int _integer(Object? value, String field) {
    if (value is! num || value < 0 || value.toInt() != value) {
      throw EnergyDataException('$field energi Firebase tidak valid.');
    }
    return value.toInt();
  }

  static DateTime _date(Object? value, String field) {
    if (value is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
      throw EnergyDataException('$field energi Firebase tidak valid.');
    }
    final parsed = DateTime.tryParse(value);
    if (parsed == null || _dateKey(parsed) != value) {
      throw EnergyDataException('$field energi Firebase tidak valid.');
    }
    return parsed;
  }

  static DateTime _timestamp(Object? value, String field) {
    if (value is! num || value.toInt() <= 0) {
      throw EnergyDataException('$field energi Firebase tidak valid.');
    }
    return DateTime.fromMillisecondsSinceEpoch(value.toInt());
  }

  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
