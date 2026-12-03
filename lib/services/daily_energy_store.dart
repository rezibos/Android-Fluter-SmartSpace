import 'package:flutter/services.dart';

class DailyEnergyRecord {
  const DailyEnergyRecord({required this.date, required this.kwh});

  final DateTime date;
  final double kwh;
}

abstract class DailyEnergyStore {
  Future<DailyEnergyRecord> load(DateTime now);

  Future<List<DailyEnergyRecord>> loadRange(DateTime from, DateTime to);

  Future<void> save({required DateTime date, required double kwh});

  static String dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

class PlatformDailyEnergyStore implements DailyEnergyStore {
  static const _channel = MethodChannel('nekouse/daily_energy');

  @override
  Future<DailyEnergyRecord> load(DateTime now) async {
    final values = await _channel.invokeMapMethod<String, dynamic>(
      'loadDailyEnergy',
    );
    final today = DailyEnergyStore.dateKey(now);
    if (values?['date'] != today) {
      return DailyEnergyRecord(date: now, kwh: 0);
    }
    return DailyEnergyRecord(
      date: now,
      kwh: (values?['kwh'] as num?)?.toDouble() ?? 0,
    );
  }

  @override
  Future<List<DailyEnergyRecord>> loadRange(DateTime from, DateTime to) async {
    final values = await _channel.invokeListMethod<Map<Object?, Object?>>(
      'loadEnergyHistory',
      {
        'from': DailyEnergyStore.dateKey(from),
        'to': DailyEnergyStore.dateKey(to),
      },
    );
    return (values ?? const []).map((value) {
      final date = DateTime.parse(value['date']! as String);
      return DailyEnergyRecord(
        date: date,
        kwh: (value['kwh'] as num?)?.toDouble() ?? 0,
      );
    }).toList()..sort((first, second) => first.date.compareTo(second.date));
  }

  @override
  Future<void> save({required DateTime date, required double kwh}) =>
      _channel.invokeMethod<void>('saveDailyEnergy', {
        'date': DailyEnergyStore.dateKey(date),
        'kwh': kwh,
      });
}

class MemoryDailyEnergyStore implements DailyEnergyStore {
  final Map<String, double> _records = {};

  @override
  Future<DailyEnergyRecord> load(DateTime now) async {
    return DailyEnergyRecord(
      date: now,
      kwh: _records[DailyEnergyStore.dateKey(now)] ?? 0,
    );
  }

  @override
  Future<List<DailyEnergyRecord>> loadRange(DateTime from, DateTime to) async {
    final records = <DailyEnergyRecord>[];
    for (
      var day = DateTime(from.year, from.month, from.day);
      !day.isAfter(to);
      day = day.add(const Duration(days: 1))
    ) {
      final value = _records[DailyEnergyStore.dateKey(day)];
      if (value != null) records.add(DailyEnergyRecord(date: day, kwh: value));
    }
    return records;
  }

  @override
  Future<void> save({required DateTime date, required double kwh}) async {
    _records[DailyEnergyStore.dateKey(date)] = kwh;
  }
}
