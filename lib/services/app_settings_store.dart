import 'package:flutter/services.dart';

import '../theme/space_theme.dart';

class AppSettings {
  const AppSettings({
    this.gasThreshold = 400,
    this.buzzerEnabled = true,
    this.notificationsEnabled = true,
    this.themeMode = SpaceThemeMode.monochrome,
  });

  final int gasThreshold;
  final bool buzzerEnabled;
  final bool notificationsEnabled;
  final SpaceThemeMode themeMode;
}

abstract class AppSettingsStore {
  Future<AppSettings> load();
  Future<void> saveGasThreshold(int value);
  Future<void> saveBuzzerEnabled(bool value);
  Future<void> saveNotificationsEnabled(bool value);
  Future<void> saveThemeMode(SpaceThemeMode value);
}

class PlatformAppSettingsStore implements AppSettingsStore {
  static const _channel = MethodChannel('nekouse/app_settings');

  @override
  Future<AppSettings> load() async {
    final values = await _channel.invokeMapMethod<String, dynamic>(
      'loadAppSettings',
    );
    return AppSettings(
      gasThreshold: (values?['gasThreshold'] as num?)?.round() ?? 400,
      buzzerEnabled: values?['buzzerEnabled'] as bool? ?? true,
      notificationsEnabled: values?['notificationsEnabled'] as bool? ?? true,
      themeMode: values?['themeMode'] == SpaceThemeMode.orange.name
          ? SpaceThemeMode.orange
          : SpaceThemeMode.monochrome,
    );
  }

  @override
  Future<void> saveGasThreshold(int value) =>
      _channel.invokeMethod<void>('saveGasThreshold', {'value': value});

  @override
  Future<void> saveBuzzerEnabled(bool value) =>
      _channel.invokeMethod<void>('saveBuzzerEnabled', {'value': value});

  @override
  Future<void> saveNotificationsEnabled(bool value) =>
      _channel.invokeMethod<void>('saveNotificationsEnabled', {'value': value});

  @override
  Future<void> saveThemeMode(SpaceThemeMode value) =>
      _channel.invokeMethod<void>('saveThemeMode', {'value': value.name});
}

class MemoryAppSettingsStore implements AppSettingsStore {
  AppSettings _settings;

  MemoryAppSettingsStore([this._settings = const AppSettings()]);

  @override
  Future<AppSettings> load() async => _settings;

  @override
  Future<void> saveGasThreshold(int value) async {
    _settings = AppSettings(
      gasThreshold: value,
      buzzerEnabled: _settings.buzzerEnabled,
      notificationsEnabled: _settings.notificationsEnabled,
      themeMode: _settings.themeMode,
    );
  }

  @override
  Future<void> saveBuzzerEnabled(bool value) async {
    _settings = AppSettings(
      gasThreshold: _settings.gasThreshold,
      buzzerEnabled: value,
      notificationsEnabled: _settings.notificationsEnabled,
      themeMode: _settings.themeMode,
    );
  }

  @override
  Future<void> saveNotificationsEnabled(bool value) async {
    _settings = AppSettings(
      gasThreshold: _settings.gasThreshold,
      buzzerEnabled: _settings.buzzerEnabled,
      notificationsEnabled: value,
      themeMode: _settings.themeMode,
    );
  }

  @override
  Future<void> saveThemeMode(SpaceThemeMode value) async {
    _settings = AppSettings(
      gasThreshold: _settings.gasThreshold,
      buzzerEnabled: _settings.buzzerEnabled,
      notificationsEnabled: _settings.notificationsEnabled,
      themeMode: value,
    );
  }
}
