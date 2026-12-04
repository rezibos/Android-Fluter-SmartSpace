import 'package:flutter/services.dart';

abstract class PumpActivityStore {
  Future<DateTime?> load();

  Future<void> save(DateTime activatedAt);
}

class PlatformPumpActivityStore implements PumpActivityStore {
  static const _channel = MethodChannel('nekouse/app_settings');

  @override
  Future<DateTime?> load() async {
    final milliseconds = await _channel.invokeMethod<int>(
      'loadPumpLastActivatedAt',
    );
    if (milliseconds == null || milliseconds <= 0) return null;
    return DateTime.fromMillisecondsSinceEpoch(milliseconds);
  }

  @override
  Future<void> save(DateTime activatedAt) => _channel.invokeMethod<void>(
    'savePumpLastActivatedAt',
    {'millisecondsSinceEpoch': activatedAt.millisecondsSinceEpoch},
  );
}

class MemoryPumpActivityStore implements PumpActivityStore {
  MemoryPumpActivityStore([this.lastActivatedAt]);

  DateTime? lastActivatedAt;

  @override
  Future<DateTime?> load() async => lastActivatedAt;

  @override
  Future<void> save(DateTime activatedAt) async {
    lastActivatedAt = activatedAt;
  }
}
