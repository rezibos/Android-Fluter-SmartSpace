import 'package:flutter/services.dart';

import '../models/energy_telemetry.dart';

abstract class EnergyDataService {
  Future<EnergyTelemetryBundle> fetch(
    DateTime from,
    DateTime to,
    DateTime hourlyDate,
  );

  Future<List<EnergyMinuteTelemetry>> fetchMinute(List<DateTime> dates);

  Future<List<EnergyDailyTelemetry>> fetchDaily(DateTime from, DateTime to);
}

class PlatformEnergyDataService implements EnergyDataService {
  static const _channel = MethodChannel('nekouse/firebase_telemetry');

  @override
  Future<EnergyTelemetryBundle> fetch(
    DateTime from,
    DateTime to,
    DateTime hourlyDate,
  ) async {
    _validateRange(from, to);
    try {
      final payloads = await Future.wait<Object?>([
        _channel.invokeMethod<Object?>('getEnergyLatest'),
        _channel.invokeMethod<Object?>('getEnergyDaily', {
          'from': _dateKey(from),
          'to': _dateKey(to),
        }),
        _channel.invokeMethod<Object?>('getEnergyHourly', {
          'date': _dateKey(hourlyDate),
        }),
      ]);
      return EnergyTelemetryBundle.fromFirebase(
        latest: payloads[0],
        daily: payloads[1] ?? const <String, Object?>{},
        hourly: payloads[2] ?? const <String, Object?>{},
      );
    } on PlatformException catch (error) {
      throw EnergyDataException(_messageForCode(error.code));
    } on EnergyDataException {
      rethrow;
    } catch (_) {
      throw const EnergyDataException('Data energi Firebase tidak valid.');
    }
  }

  @override
  Future<List<EnergyMinuteTelemetry>> fetchMinute(List<DateTime> dates) async {
    if (dates.isEmpty || dates.length > 2) {
      throw const EnergyDataException('Rentang data menit tidak valid.');
    }
    try {
      final value = await _channel.invokeMethod<Object?>('getEnergyMinute', {
        'dates': dates.map(_dateKey).toList(growable: false),
      });
      return EnergyTelemetryBundle.parseMinutes(
        value ?? const <String, Object?>{},
      );
    } on PlatformException catch (error) {
      throw EnergyDataException(_messageForCode(error.code));
    } on EnergyDataException {
      rethrow;
    } catch (_) {
      throw const EnergyDataException('Data energi Firebase tidak valid.');
    }
  }

  @override
  Future<List<EnergyDailyTelemetry>> fetchDaily(
    DateTime from,
    DateTime to,
  ) async {
    _validateRange(from, to);
    try {
      final value = await _channel.invokeMethod<Object?>('getEnergyDaily', {
        'from': _dateKey(from),
        'to': _dateKey(to),
      });
      return EnergyTelemetryBundle.parseDaily(
        value ?? const <String, Object?>{},
      );
    } on PlatformException catch (error) {
      throw EnergyDataException(_messageForCode(error.code));
    } on EnergyDataException {
      rethrow;
    } catch (_) {
      throw const EnergyDataException('Data energi Firebase tidak valid.');
    }
  }
}

class MemoryEnergyDataService implements EnergyDataService {
  MemoryEnergyDataService({
    required this.bundle,
    this.minutes = const [],
    List<EnergyDailyTelemetry>? daily,
  }) : daily = daily ?? bundle.daily;

  EnergyTelemetryBundle bundle;
  List<EnergyMinuteTelemetry> minutes;
  List<EnergyDailyTelemetry> daily;
  EnergyDataException? nextFailure;
  final calls = <({DateTime from, DateTime to, DateTime hourlyDate})>[];
  final minuteCalls = <List<DateTime>>[];
  final dailyCalls = <({DateTime from, DateTime to})>[];

  @override
  Future<EnergyTelemetryBundle> fetch(
    DateTime from,
    DateTime to,
    DateTime hourlyDate,
  ) async {
    _validateRange(from, to);
    calls.add((from: from, to: to, hourlyDate: hourlyDate));
    final failure = nextFailure;
    nextFailure = null;
    if (failure != null) throw failure;
    return bundle;
  }

  @override
  Future<List<EnergyMinuteTelemetry>> fetchMinute(List<DateTime> dates) async {
    if (dates.isEmpty || dates.length > 2) {
      throw const EnergyDataException('Rentang data menit tidak valid.');
    }
    minuteCalls.add(List.unmodifiable(dates));
    final failure = nextFailure;
    nextFailure = null;
    if (failure != null) throw failure;
    return List.unmodifiable(minutes);
  }

  @override
  Future<List<EnergyDailyTelemetry>> fetchDaily(
    DateTime from,
    DateTime to,
  ) async {
    _validateRange(from, to);
    dailyCalls.add((from: from, to: to));
    final failure = nextFailure;
    nextFailure = null;
    if (failure != null) throw failure;
    return List.unmodifiable(
      daily.where(
        (record) => !record.date.isBefore(from) && !record.date.isAfter(to),
      ),
    );
  }
}

void _validateRange(DateTime from, DateTime to) {
  if (from.isAfter(to)) {
    throw const EnergyDataException('Rentang data energi tidak valid.');
  }
}

String _dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

String _messageForCode(String code) => switch (code) {
  'UNAUTHENTICATED' => 'Sesi login Firebase tidak tersedia.',
  'PERMISSION_DENIED' => 'Akun tidak diizinkan membaca data energi.',
  'NO_DATA' => 'Data energi Firebase belum tersedia.',
  'INVALID_RANGE' => 'Rentang data energi tidak valid.',
  _ => 'Tidak dapat membaca data energi dari Firebase.',
};
