import 'package:flutter/services.dart';

import '../models/sensor_snapshot.dart';

class SensorDataException implements Exception {
  const SensorDataException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class SensorDataService {
  Future<SensorSnapshot> fetchLatest();

  Future<List<SensorSnapshot>> fetchHistory(DateTime from, DateTime to);
}

class PlatformSensorDataService implements SensorDataService {
  static const _channel = MethodChannel('nekouse/firebase_telemetry');

  @override
  Future<SensorSnapshot> fetchLatest() async {
    try {
      final payload = await _channel.invokeMethod<Object?>('getLatest');
      return SensorSnapshot.fromJson(_stringMap(payload));
    } on PlatformException catch (error) {
      throw SensorDataException(_messageForCode(error.code));
    } on SensorDataException {
      rethrow;
    } catch (_) {
      throw const SensorDataException('Data sensor Firebase tidak valid.');
    }
  }

  @override
  Future<List<SensorSnapshot>> fetchHistory(DateTime from, DateTime to) async {
    if (from.isAfter(to)) {
      throw const SensorDataException('Rentang waktu riwayat tidak valid.');
    }
    try {
      final payload = await _channel.invokeMethod<Object?>('getHistory', {
        'fromMs': from.millisecondsSinceEpoch,
        'toMs': to.millisecondsSinceEpoch,
      });
      if (payload is! List) {
        throw const SensorDataException('Data riwayat Firebase tidak valid.');
      }
      return payload
          .map((entry) => SensorSnapshot.fromJson(_stringMap(entry)))
          .toList()
        ..sort(
          (first, second) => (first.recordedAt ?? DateTime(1970)).compareTo(
            second.recordedAt ?? DateTime(1970),
          ),
        );
    } on PlatformException catch (error) {
      throw SensorDataException(_messageForCode(error.code));
    } on SensorDataException {
      rethrow;
    } catch (_) {
      throw const SensorDataException('Data riwayat Firebase tidak valid.');
    }
  }

  static Map<String, dynamic> _stringMap(Object? value) {
    if (value is! Map) {
      throw const SensorDataException('Data sensor Firebase tidak valid.');
    }
    return value.map((key, entry) => MapEntry(key.toString(), entry));
  }

  static String _messageForCode(String code) => switch (code) {
    'UNAUTHENTICATED' => 'Sesi login Firebase tidak tersedia.',
    'PERMISSION_DENIED' => 'Akun tidak diizinkan membaca data sensor.',
    'NO_DATA' => 'Data sensor belum tersedia.',
    'INVALID_RANGE' => 'Rentang waktu riwayat tidak valid.',
    _ => 'Tidak dapat membaca data sensor dari Firebase.',
  };
}

class MemorySensorDataService implements SensorDataService {
  MemorySensorDataService({this.latest, List<SensorSnapshot>? history})
    : history = history ?? <SensorSnapshot>[];

  SensorSnapshot? latest;
  final List<SensorSnapshot> history;
  SensorDataException? nextFailure;

  @override
  Future<SensorSnapshot> fetchLatest() async {
    final failure = nextFailure;
    nextFailure = null;
    if (failure != null) throw failure;
    final value = latest;
    if (value == null) {
      throw const SensorDataException('Data sensor belum tersedia.');
    }
    return value;
  }

  @override
  Future<List<SensorSnapshot>> fetchHistory(DateTime from, DateTime to) async {
    final failure = nextFailure;
    nextFailure = null;
    if (failure != null) throw failure;
    if (from.isAfter(to)) {
      throw const SensorDataException('Rentang waktu riwayat tidak valid.');
    }
    return history.where((snapshot) {
      final recordedAt = snapshot.recordedAt;
      return recordedAt != null &&
          !recordedAt.isBefore(from) &&
          !recordedAt.isAfter(to);
    }).toList();
  }
}
