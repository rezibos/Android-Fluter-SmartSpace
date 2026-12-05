import 'package:flutter/services.dart';

class DeviceActivityStore {
  DeviceActivityStore(this.deviceId);

  static const _channel = MethodChannel('nekouse/app_settings');

  final String deviceId;

  Future<DateTime?> load() async {
    final milliseconds = await _channel.invokeMethod<int>(
      'loadDeviceLastActivatedAt',
      {'deviceId': deviceId},
    );
    if (milliseconds == null || milliseconds <= 0) return null;
    return DateTime.fromMillisecondsSinceEpoch(milliseconds);
  }

  Future<void> save(DateTime activatedAt) =>
      _channel.invokeMethod<void>('saveDeviceLastActivatedAt', {
        'deviceId': deviceId,
        'millisecondsSinceEpoch': activatedAt.millisecondsSinceEpoch,
      });
}
